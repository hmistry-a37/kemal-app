require "kemal"
require "json"

# Simple health check
get "/health" do |env|
  env.response.content_type = "application/json"
  {
    status: "healthy",
    timestamp: Time.utc.to_s,
    version: "1.0.0"
  }.to_json
end

# API info
get "/api/info" do |env|
  env.response.content_type = "application/json"
  {
    name: "Kemal Production API",
    version: "1.0.0",
    status: "running"
  }.to_json
end

# Users endpoint
get "/api/users" do |env|
  env.response.content_type = "application/json"
  users = [
    {id: 1, name: "Harshil Mistry", email: "hm@example.com"},
  ]
  {users: users, count: users.size}.to_json
end

puts "Starting Kemal Production API on port 3000..."
Kemal.run 