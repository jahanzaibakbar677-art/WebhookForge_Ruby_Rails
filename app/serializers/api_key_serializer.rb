class ApiKeySerializer
  def initialize(api_key)
    @api_key = api_key
  end

  def as_json
    {
      id: @api_key.id,
      name: @api_key.name,
      last_used_at: @api_key.last_used_at&.iso8601,
      revoked: @api_key.revoked?,
      created_at: @api_key.created_at.iso8601
    }
  end
end
