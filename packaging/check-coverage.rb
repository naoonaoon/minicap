require "json"
require "open3"

def read_command(*args)
  output, status = Open3.capture2(*args)
  abort "Could not read #{args.first} data." unless status.success?
  output
end

base, head = ARGV
abort "Supply base and head revisions." unless base && head
head = read_command("git", "rev-parse", "--verify", "--end-of-options", "#{head}^{commit}").strip
diff = ["git", "diff", "--no-renames", "--no-ext-diff", "#{base}...#{head}"]
paths = read_command(*diff, "--name-only", "-z", "--", "app", "model").split("\0")
tests, production = paths.partition do |path|
  path.end_with?("_test.odin") || path.match?(%r{\Aapp/controller/[^/]+_smoke\.odin\z})
end
production.delete_if { |path| path.start_with?("model/testdata/") }
if production == ["app/Info.plist"]
  edits = read_command(*diff, "-U0", "--", production.first).lines.grep(/^[+-](?![+-])/)
  exit if edits.size == 2 && edits.all? { |line| line.match?(%r{^[+-]\s*<key>CFBundleShortVersionString</key>\s*<string>\d+\.\d+\.\d+</string>\s*$}) }
end
exit if production.empty?

pr = JSON.parse(File.read(ENV.fetch("GITHUB_EVENT_PATH"))).fetch("pull_request")
body = pr["body"].to_s.gsub(/<!--.*?-->/m, "").strip
kind = body[/^Change: (feature|fix|refactor)\s*$/, 1]
abort "Describe the change type in the PR template." unless kind
if kind == "fix" || pr["title"].match?(/\bfix(es)?\b/i)
  abort "Record the failing and passing regression results." unless
    body.match?(/^Before: \S.+/) && body.match?(/^After: \S.+/)
end

if body.match?(/^Exception: (existing coverage|no behavior change) - \S.+/)
  repo = ENV.fetch("GITHUB_REPOSITORY")
  reviews = JSON.parse(read_command("gh", "api", "--paginate", "--slurp",
                                    "repos/#{repo}/pulls/#{pr.fetch('number')}/reviews")).flatten
  decisions = reviews.select do |review|
    review["commit_id"] == head && review.dig("user", "id") != pr.dig("user", "id") &&
      %w[OWNER MEMBER COLLABORATOR].include?(review["author_association"]) &&
      %w[APPROVED CHANGES_REQUESTED DISMISSED].include?(review["state"])
  end
  exit if decisions.group_by { |r| r.dig("user", "id") }.values.any? { |rs| rs.last["state"] == "APPROVED" }
  abort "An independent maintainer must approve the exception at this revision. Then rerun the job."
end

tests.each do |path|
  patch = read_command(*diff, "-U0", "--", ":(literal)#{path}")
  next unless patch.match?(/^\+[ \t]*(?:assert\(|(?:if[ \t]+![ \t]*)?testing\.expect\w*\(\w+,)(?!\s*true\s*\))/)
  exit if body.lines.any? { |line| line.start_with?("Test: #{path} - ") && !line.split(" - ", 2).last.strip.empty? }
end
abort "Add a behavior assertion and describe its expected outcome in Test, or request a reviewed exception."
