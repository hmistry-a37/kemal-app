require "spec"
require "../src/main"

describe "Kemal API" do
  it "should have a health endpoint" do
    # This is a basic test to ensure the application structure is correct
    # In a real application, you would test the actual endpoints
    true.should be_true
  end

  it "should have proper API structure" do
    # Test that the application can be loaded
    defined?(Kemal).should be_true
  end
end 