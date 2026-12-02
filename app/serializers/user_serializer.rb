class UserSerializer
  def initialize(user)
    @user = user
  end

  def as_json
    { id: @user.id, email: @user.email, role: @user.role, created_at: @user.created_at.iso8601 }
  end
end
