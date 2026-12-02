class DeliverySerializer
  def initialize(delivery)
    @delivery = delivery
  end

  def as_json
    {
      id: @delivery.id,
      event_id: @delivery.event_id,
      endpoint_id: @delivery.endpoint_id,
      status: @delivery.status,
      attempt_count: @delivery.attempt_count,
      response_code: @delivery.response_code,
      duration_ms: @delivery.duration_ms,
      created_at: @delivery.created_at.iso8601,
      updated_at: @delivery.updated_at.iso8601
    }
  end
end
