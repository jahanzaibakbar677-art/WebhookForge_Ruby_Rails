class EndpointSerializer
  def initialize(endpoint)
    @endpoint = endpoint
  end

  def as_json
    {
      id: @endpoint.id,
      url: @endpoint.url,
      active: @endpoint.active,
      subscribed_event_types: @endpoint.subscribed_event_types,
      created_at: @endpoint.created_at.iso8601
    }
  end
end
