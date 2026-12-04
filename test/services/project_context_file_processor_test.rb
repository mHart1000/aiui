require "test_helper"

class ProjectContextFileProcessorTest < ActiveSupport::TestCase
  def upload(content, filename: "notes.txt", content_type: "text/plain")
    file = Tempfile.new([ "project-context", File.extname(filename) ], binmode: true)
    file.write(content)
    file.rewind
    ActionDispatch::Http::UploadedFile.new(tempfile: file, filename: filename, type: content_type)
  end

  test "extracts and sanitizes a text project file" do
    result = ProjectContextFileProcessor.call(upload: upload("Project fact", filename: "../notes.md"))

    assert_equal "notes.md", result.filename
    assert_equal "Project fact", result.text
    assert_equal "md", result.format
  end

  test "normalizes JSON and caps extracted text" do
    result = ProjectContextFileProcessor.call(upload: upload('{"fact":"value"}', filename: "data.json"))
    assert_equal "{\n  \"fact\": \"value\"\n}", result.text

    capped = ProjectContextFileProcessor.call(
      upload: upload("x" * (ProjectContextFileProcessor::MAX_TEXT_CHARS + 1))
    )
    assert_equal ProjectContextFileProcessor::MAX_TEXT_CHARS, capped.text.length
  end

  test "rejects unsupported and empty files" do
    error = assert_raises(ProjectContextFileProcessor::Error) do
      ProjectContextFileProcessor.call(upload: upload("content", filename: "notes.csv"))
    end
    assert_match(/Supported project files/, error.message)

    error = assert_raises(ProjectContextFileProcessor::Error) do
      ProjectContextFileProcessor.call(upload: upload("  "))
    end
    assert_match(/does not contain extractable text/, error.message)
  end
end
