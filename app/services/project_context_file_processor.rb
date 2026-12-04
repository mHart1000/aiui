require "pdf/reader"
require "docx"
require "zip"

class ProjectContextFileProcessor
  MAX_BYTES = 8.megabytes
  MAX_TEXT_CHARS = 128_000
  MAX_PDF_PAGES = 300
  FORMATS = {
    ".pdf" => "pdf",
    ".txt" => "txt",
    ".md" => "md",
    ".markdown" => "md",
    ".docx" => "docx",
    ".json" => "json"
  }.freeze

  Result = Data.define(:filename, :text, :format)
  class Error < StandardError; end

  def self.call(upload:)
    new(upload).call
  end

  def initialize(upload)
    @upload = upload
  end

  def call
    validate_upload!
    format = FORMATS[File.extname(@upload.original_filename.to_s).downcase]
    raise Error, "Supported project files are PDF, TXT, Markdown, DOCX, and JSON." unless format

    text = extract(format).to_s.strip
    raise Error, "The project file does not contain extractable text." if text.blank?

    Result.new(
      filename: sanitized_filename,
      text: text[0, MAX_TEXT_CHARS],
      format: format
    )
  rescue PDF::Reader::Error, Zip::Error, Errno::ENOENT, Nokogiri::XML::SyntaxError, JSON::ParserError => e
    Rails.logger.warn("ProjectContextFileProcessor: #{e.class}: #{e.message}")
    raise Error, "The project file could not be read."
  ensure
    @upload.tempfile.rewind if @upload.respond_to?(:tempfile) && @upload.tempfile.respond_to?(:rewind)
  end

  private

  def validate_upload!
    unless @upload.respond_to?(:tempfile) && @upload.tempfile.respond_to?(:path) && @upload.respond_to?(:original_filename)
      raise Error, "A project file is required."
    end
    raise Error, "The project file must be #{MAX_BYTES / 1.megabyte} MiB or smaller." if @upload.size > MAX_BYTES
  end

  def extract(format)
    case format
    when "pdf"
      reader = PDF::Reader.new(@upload.tempfile.path)
      raise Error, "PDFs can contain at most #{MAX_PDF_PAGES} pages." if reader.page_count > MAX_PDF_PAGES
      reader.pages.map(&:text).join("\n\n")
    when "docx"
      Docx::Document.open(@upload.tempfile.path).paragraphs.map(&:text).reject(&:empty?).join("\n\n")
    when "json"
      raw = File.read(@upload.tempfile.path, encoding: "bom|utf-8")
      JSON.pretty_generate(JSON.parse(raw))
    else
      File.read(@upload.tempfile.path, encoding: "bom|utf-8")
    end
  rescue ArgumentError, Encoding::InvalidByteSequenceError, Encoding::UndefinedConversionError
    raise Error, "The project file must contain UTF-8 text."
  end

  def sanitized_filename
    raw = @upload.original_filename.to_s.tr("\\", "/")
    ActiveStorage::Filename.new(File.basename(raw)).sanitized.sub(/\A[.\s-]+/, "").presence || "project-file"
  end

end
