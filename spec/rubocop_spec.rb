require "open3"

RSpec.describe "RuboCop" do
  it "loads the project configuration before inspecting files" do
    output, status = Open3.capture2e(
      "bundle", "exec", "rubocop", "--list-target-files", "Gemfile"
    )

    expect(status).to be_success, output
  end

  it "keeps generated Relaton locks out of Git", :aggregate_failures do
    files, err, status = Open3.capture3("git", "ls-files", "--cached",
                                        "--others", "--exclude-standard", "--",
                                        "spec/relatondb/cache/v2/*/.lock")

    expect(status).to be_success, err
    expect(files).to be_empty
  end
end
