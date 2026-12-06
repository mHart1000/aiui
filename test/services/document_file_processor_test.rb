require "test_helper"

class DocumentFileProcessorTest < ActiveSupport::TestCase
  def upload(content, filename: "notes.txt", content_type: "text/plain")
    file = Tempfile.new([ "project-context", File.extname(filename) ], binmode: true)
    file.write(content)
    file.rewind
    ActionDispatch::Http::UploadedFile.new(tempfile: file, filename: filename, type: content_type)
  end

  test "extracts and sanitizes a text project file" do
    result = DocumentFileProcessor.call(upload: upload("Project fact", filename: "../notes.md"))

    assert_equal "notes.md", result.filename
    assert_equal "Project fact", result.text
  end

  test "normalizes JSON and caps extracted text" do
    result = DocumentFileProcessor.call(upload: upload('{"fact":"value"}', filename: "data.json"))
    assert_equal "{\n  \"fact\": \"value\"\n}", result.text

    capped = DocumentFileProcessor.call(
      upload: upload("x" * (DocumentFileProcessor::DEFAULT_TEXT_CHARS + 1))
    )
    assert_equal DocumentFileProcessor::DEFAULT_TEXT_CHARS, capped.text.length
  end

  test "rejects unsupported and empty files" do
    error = assert_raises(DocumentFileProcessor::Error) do
      DocumentFileProcessor.call(upload: upload("content", filename: "notes.csv"))
    end
    assert_match(/Supported document formats/, error.message)

    error = assert_raises(DocumentFileProcessor::Error) do
      DocumentFileProcessor.call(upload: upload("  "))
    end
    assert_match(/does not contain extractable text/, error.message)
  end

  test "rejects DOCX archives that exceed decompression limits" do
    processor = DocumentFileProcessor.new(
      upload: upload("zip", filename: "notes.docx"),
      max_text_chars: DocumentFileProcessor::DEFAULT_TEXT_CHARS,
      allowed_formats: [ "docx" ]
    )
    oversized = Struct.new(:entries).new([
      Struct.new(:size).new(DocumentFileProcessor::MAX_DOCX_UNCOMPRESSED_BYTES + 1)
    ])

    Zip::File.stub(:open, ->(_path, &block) { block.call(oversized) }) do
      error = assert_raises(DocumentFileProcessor::Error) { processor.send(:validate_docx_archive!) }
      assert_match(/expand to at most/, error.message)
    end

    crowded = Struct.new(:entries).new(
      Array.new(DocumentFileProcessor::MAX_DOCX_ENTRIES + 1) { Struct.new(:size).new(0) }
    )
    Zip::File.stub(:open, ->(_path, &block) { block.call(crowded) }) do
      error = assert_raises(DocumentFileProcessor::Error) { processor.send(:validate_docx_archive!) }
      assert_match(/archive entries/, error.message)
    end
  end
end
