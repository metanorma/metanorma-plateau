require "open3"

RSpec.describe "RuboCop" do
  it "loads the project configuration before inspecting files" do
    output, status = Open3.capture2e(
      "bundle", "exec", "rubocop", "--list-target-files", "Gemfile"
    )

    expect(status).to be_success, output
  end
end
