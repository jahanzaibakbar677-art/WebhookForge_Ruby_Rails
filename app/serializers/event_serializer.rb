class EventSerializer
  def initialize(event)
    @event = event
  end

  def as_json
    {
      id: @event.id,
      event_type: @event.event_type,
      payload: @event.payload,
      occurred_at: @event.occurred_at&.iso8601,
      created_at: @event.created_at.iso8601
    }
  end
end
