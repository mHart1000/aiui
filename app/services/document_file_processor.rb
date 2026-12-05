require "marcel"
require "pdf/reader"
require "docx"
require "zip"

class DocumentFileProcessor
  MAX_BYTES = 8.megabytes
  MAX_PDF_PAGES = 300
  MAX_DOCX_ENTRIES = 2_000
  MAX_DOCX_UNCOMPRESSED_BYTES = 64.megabytes
  MIN_TEXT_CHARS = 1_000
  DEFAULT_TEXT_CHARS = 128_000
  MAX_TEXT_CHARS = 512_000
  FORMATS = {
    ".pdf" => "pdf",
    ".txt" => "txt",
    ".md" => "md",
    ".markdown" => "md",
    ".docx" => "docx",
    ".json" => "json"
  }.freeze

  Result = Data.define(:filename, :text) do
    def source
      { "filename" => filename, "text" => text }
    end
  end

  class Error < StandardError; end

  def self.call(upload:, max_text_chars: DEFAULT_TEXT_CHARS, allowed_formats: FORMATS.values)
    new(upload: upload, max_text_chars: max_text_chars, allowed_formats: allowed_formats).call
  end

  def self.text_limit(value)
    limit = Integer(value)
    return limit if limit.between?(MIN_TEXT_CHARS, MAX_TEXT_CHARS)

    raise Error, "Document text limit must be between #{MIN_TEXT_CHARS} and #{MAX_TEXT_CHARS} characters."
  rescue ArgumentError, TypeError
    raise Error, "Document text limit must be a whole number."
  end

  def initialize(upload:, max_text_chars:, allowed_formats:)
    @upload = upload
    @max_text_chars = Integer(max_text_chars)
    @allowed_formats = allowed_formats.map(&:to_s)
  rescue ArgumentError, TypeError
    raise Error, "Document text limit must be a whole number."
  end

  def call
    validate_upload!
    format = format_for_upload
    text = extract(format).to_s.strip
    raise Error, "The document does not contain extractable text." if text.blank?

    Result.new(filename: sanitized_filename, text: text[0, @max_text_chars])
  rescue PDF::Reader::Error, Zip::Error, Errno::ENOENT, Nokogiri::XML::SyntaxError, JSON::ParserError => e
    Rails.logger.warn("DocumentFileProcessor: #{e.class}: #{e.message}")
    raise Error, "The document could not be read."
  ensure
    @upload.tempfile.rewind if @upload.respond_to?(:tempfile) && @upload.tempfile.respond_to?(:rewind)
  end

  private

  def validate_upload!
    unless @upload.respond_to?(:tempfile) && @upload.tempfile.respond_to?(:path) && @upload.respond_to?(:original_filename)
      raise Error, "A document file is required."
    end
    raise Error, "Each document must be #{MAX_BYTES / 1.megabyte} MiB or smaller." if @upload.size > MAX_BYTES
    raise Error, "Document extraction budget is invalid." unless @max_text_chars.between?(1, MAX_TEXT_CHARS)
  end

  def format_for_upload
    format = FORMATS[File.extname(@upload.original_filename.to_s).downcase]
    unless format && @allowed_formats.include?(format)
      names = @allowed_formats.map(&:upcase).join(", ")
      raise Error, "Supported document formats are #{names}."
    end
    if format == "pdf" && detected_type != "application/pdf"
      raise Error, "The selected file is not a valid PDF."
    end
    format
  end

  def extract(format)
    case format
    when "pdf"
      extract_pdf
    when "docx"
      validate_docx_archive!
      Docx::Document.open(@upload.tempfile.path).paragraphs.map(&:text).reject(&:empty?).join("\n\n")
    when "json"
      raw = File.read(@upload.tempfile.path, encoding: "bom|utf-8")
      JSON.pretty_generate(JSON.parse(raw))
    else
      File.read(@upload.tempfile.path, encoding: "bom|utf-8")
    end
  rescue ArgumentError, Encoding::InvalidByteSequenceError, Encoding::UndefinedConversionError
    raise Error, "The document must contain UTF-8 text."
  end

  def extract_pdf
    reader = PDF::Reader.new(@upload.tempfile.path)
    raise Error, "PDFs can contain at most #{MAX_PDF_PAGES} pages." if reader.page_count > MAX_PDF_PAGES

    text = +""
    reader.pages.each do |page|
      break if text.length >= @max_text_chars

      page_text = page.text.to_s.strip
      next if page_text.blank?

      separator = text.empty? ? "" : "\n\n"
      available = @max_text_chars - text.length - separator.length
      break unless available.positive?

      text << separator << page_text[0, available]
    end
    text
  end

  def validate_docx_archive!
    Zip::File.open(@upload.tempfile.path) do |archive|
      entries = archive.entries
      if entries.length > MAX_DOCX_ENTRIES
        raise Error, "DOCX files can contain at most #{MAX_DOCX_ENTRIES} archive entries."
      end
      if entries.sum(&:size) > MAX_DOCX_UNCOMPRESSED_BYTES
        raise Error, "DOCX files can expand to at most #{MAX_DOCX_UNCOMPRESSED_BYTES / 1.megabyte} MiB."
      end
    end
  end

  def detected_type
    @upload.tempfile.rewind
    Marcel::MimeType.for(@upload.tempfile)
  ensure
    @upload.tempfile.rewind
  end

  def sanitized_filename
    raw = @upload.original_filename.to_s.tr("\\", "/")
    ActiveStorage::Filename.new(File.basename(raw)).sanitized.sub(/\A[.\s-]+/, "").presence || "document"
  end
end
