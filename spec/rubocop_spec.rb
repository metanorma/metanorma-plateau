require "open3"

RSpec.describe "RuboCop" do
  it "loads the project configuration before inspecting files" do
    output, status = Open3.capture2e(
      "bundle", "exec", "rubocop", "--list-target-files", "Gemfile"
    )

    expect(status).to be_success, output
  end

  it "keeps generated Relaton locks out of the changeset" do
    files, status = Open3.capture2e(
      "git", "ls-files", "--cached", "--others", "--exclude-standard",
      "--", "spec/relatondb/cache/v2/*/.lock"
    )

    expect(status.success? && files.empty?).to be(true), files
  end
end
