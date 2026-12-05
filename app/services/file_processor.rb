require "marcel"

class FileProcessor
  Result = Data.define(:image, :document)

  def self.call(upload:, max_document_text_chars: DocumentFileProcessor::DEFAULT_TEXT_CHARS, allowed_document_formats: DocumentFileProcessor::FORMATS.values, allow_images: true)
    unless upload.respond_to?(:tempfile) && upload.tempfile.respond_to?(:path)
      raise DocumentFileProcessor::Error, "A file is required."
    end

    content_type = detected_type(upload)
    if allow_images && ImageAttachmentProcessor::ACCEPTED_TYPES.include?(content_type)
      Result.new(image: ImageAttachmentProcessor.call(upload: upload, content_type: content_type), document: nil)
    else
      Result.new(
        image: nil,
        document: DocumentFileProcessor.call(
          upload: upload,
          max_text_chars: max_document_text_chars,
          allowed_formats: allowed_document_formats
        )
      )
    end
  end

  def self.detected_type(upload)
    upload.tempfile.rewind
    Marcel::MimeType.for(upload.tempfile)
  ensure
    upload.tempfile.rewind
  end
end
