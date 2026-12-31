# frozen_string_literal: true

require 'json'
require 'minitest/autorun'
require 'open3'
require 'time'
require 'tmpdir'

class CIDurationsPrecheckTest < Minitest::Test
  PRECHECK = File.expand_path('../durations-precheck', __dir__)
  STARTED_AT = Time.utc(2026, 12, 31, 8)
  WORKFLOW = <<~YAML
    jobs:
      lint: { name: Lint }
      tests: { name: Tests }
      coverage: { name: Coverage, needs: tests }
      merge-with-main: { needs: [lint, tests, coverage] }
      deploy: { needs: [lint, tests, coverage] }
  YAML
  FAKE_GH = <<~'RUBY'
    #!/usr/bin/env ruby
    require 'json'
    answers = JSON.parse(File.read(File.join(__dir__, 'answers.json')))
    abort(answers['error']) if answers['error']
    path = ARGV.last.delete_prefix('repos/{owner}/{repo}/')
    puts JSON.generate(answers.find { |prefix, _| path.start_with?(prefix) }.last)
  RUBY

  def test_runs_the_audit_when_the_median_is_above_three_minutes
    output, _, status = precheck(site: [ci_run(tests: 175, coverage: 15)] * 5)

    assert_equal 0, status
    assert_includes output, 'site: 190s median over the last 5 successful runs of develop, above the 180s limit'
    assert_includes output, 'Tests (1,2) > Coverage'
  end

  def test_skips_when_the_median_is_within_three_minutes_despite_slow_runs
    output, error, status = precheck(site: ([ci_run(tests: 100)] * 3) + ([ci_run(tests: 400)] * 2))

    assert_equal [1, ''], [status, error]
    assert_includes output, 'site: 110s median over the last 5 successful runs of develop, within the 180s limit'
  end

  def test_leaves_the_wait_for_a_runner_out
    _, _, status = precheck(site: [ci_run(tests: 100, wait: 600)] * 5)

    assert_equal 1, status
  end

  def test_ignores_the_runs_made_before_the_jobs_changed
    output, _, status = precheck(site: ([ci_run(tests: 100)] * 5) + ([ci_run(tests: 900, groups: ['1'])] * 5))

    assert_equal 1, status
    assert_includes output, 'site: 110s median over the last 5 successful runs'
  end

  def test_gives_no_verdict_on_too_few_runs
    output, error, status = precheck(site: [ci_run(tests: 900)] * 4)

    assert_equal [1, ''], [status, error]
    assert_includes output, 'site: no verdict, 4 successful runs of develop with the current jobs, 5 needed'
  end

  def test_reports_an_outage_when_github_is_down
    ['gh: Server Error (HTTP 502)', 'gh: API rate limit exceeded (HTTP 403)', 'error connecting to api.github.com'].each do |message|
      output, error, status = precheck(error: message)

      assert_equal [75, ''], [status, error]
      assert_includes output, message
    end
  end

  def test_fails_loudly_when_github_refuses_the_request
    _, error, status = precheck(error: 'gh: Not Found (HTTP 404)')

    assert_equal 1, status
    assert_includes error, 'HTTP 404'
  end

  private

  def ci_run(tests:, coverage: 10, wait: 5, groups: ['1,2', '3,4'])
    test_jobs = groups.map { |group| job("Tests (#{group})", wait, tests - (group == groups.first ? 0 : 20)) }
    [job('Lint', wait, 30), *test_jobs, job('Coverage', (wait * 2) + tests, coverage)]
  end

  def job(name, start, duration)
    { name:, created_at: STARTED_AT.iso8601, started_at: (STARTED_AT + start).iso8601, completed_at: (STARTED_AT + start + duration).iso8601 }
  end

  def precheck(site: [], error: nil)
    Dir.mktmpdir do |directory|
      File.write(File.join(directory, 'gh'), FAKE_GH, perm: 0o755)
      File.write(File.join(directory, 'answers.json'), JSON.generate(error ? { error: } : answers(site)))
      output, errors, status = Open3.capture3({ 'PATH' => "#{directory}:#{ENV.fetch('PATH')}" }, PRECHECK)
      [output, errors, status.exitstatus]
    end
  end

  def answers(site)
    {
      'actions/workflows/site-ci_cd.yml/runs' => { workflow_runs: site.each_index.map { |id| { id:, head_sha: 'abc', html_url: "https://example.com/#{id}" } } },
      'actions/workflows/api-ci_cd.yml/runs' => { workflow_runs: [] },
      'contents/' => { content: [WORKFLOW].pack('m') },
      **site.each_with_index.to_h { |jobs, id| ["actions/runs/#{id}/jobs", { jobs: }] },
    }
  end
end
