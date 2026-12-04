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
    assert_equal "md", result.format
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
end
