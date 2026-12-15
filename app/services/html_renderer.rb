class HtmlRenderer
  UNABLE_TO_RENDER_BLOCK_PATTERN = /unable to render block/i
  class ContentBlockNotFoundError < StandardError
    attr_reader :embed_codes

    def initialize(embed_codes)
      @embed_codes = Array(embed_codes)
      super("Content blocks not found for embed codes: #{@embed_codes.join(', ')}")
    end
  end

  def self.render_hash(hash)
    hash.each_value do |part|
      part[:body] = render_html(part[:body])
    end
  end

  def self.render_html(document)
    return "" if document.blank?

    html_content = Govspeak::Document.new(document).to_html
    references = ContentBlockTools::ContentBlockReference.find_all_in_document(html_content).uniq

    missing_embed_codes = []

    references.each do |ref|
      api_response = fetch_content_block(ref)

      if api_response.nil?
        missing_embed_codes << ref.embed_code
        next
      end

      block = build_content_block(embed_code: ref.embed_code, api_response: api_response)
      rendered_block = block.render

      if rendered_block.to_s.match(UNABLE_TO_RENDER_BLOCK_PATTERN)
        missing_embed_codes << ref.embed_code
        next
      end

      html_content.gsub!(ref.embed_code) { block.render }
    end

    raise ContentBlockNotFoundError, missing_embed_codes if missing_embed_codes.any?

    html_content.strip
  end

  def self.build_from_publishing_api(reference)
    api_response = fetch_content_block(reference)
    raise ContentBlockNotFoundError, "Content block not found for embed code #{reference.embed_code}" if api_response.nil?

    build_content_block(embed_code: reference.embed_code, api_response: api_response)
  end

  # Embed codes can identify a block by its alias or by its content ID
  def self.fetch_content_block(reference)
    if reference.identifier_is_alias?
      Services.publishing_api.get_content_items(
        content_id_aliases: [reference.identifier],
        document_type: reference.document_type,
      ).parsed_content["results"].first
    else
      Services.publishing_api.get_content(reference.identifier).parsed_content
    end
  rescue GdsApi::HTTPNotFound
    nil
  end

  def self.build_content_block(embed_code:, api_response:)
    ContentBlockTools::ContentBlock.new(
      content_id: api_response["content_id"],
      title: api_response["title"],
      document_type: api_response["document_type"],
      details: api_response["details"],
      embed_code: embed_code,
    )
  end
end
