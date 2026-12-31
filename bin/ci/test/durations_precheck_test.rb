# frozen_string_literal: true

require 'json'
require 'minitest/autorun'
require 'open3'
require 'time'
require 'tmpdir'

class CIDurationsPrecheckTest < Minitest::Test
  PRECHECK = File.expand_path('../durations-precheck', __dir__)
  STARTED_AT = Time.utc(2026, 12, 31, 8)
  AUDITS_QUERY = 'search/issues?q=repo:{owner}/{repo}+is:pr+is:merged+base:develop+head:feature/ci-durations-audit&per_page=100'
  RUNS_QUERY = 'branch=%s&event=push&status=success&per_page=10'
  WORKFLOWS = { site: 'site-ci_cd.yml', siade: 'api-ci_cd.yml' }.freeze
  GATES = { site: 'merge-with-main', siade: 'deploy' }.freeze
  SPLIT_JOBS = {
    'swagger' => { 'name' => 'Check Swagger generation' },
    'tests' => { 'name' => 'Tests' },
    'coverage' => { 'name' => 'Coverage', 'needs' => 'tests' },
    'quality' => { 'name' => 'Duplication and complexity' },
  }.freeze
  SINGLE_JOB = SPLIT_JOBS.except('coverage').freeze
  FAKE_GH = <<~'RUBY'
    #!/usr/bin/env ruby
    require 'json'
    answer = JSON.parse(File.read(File.join(__dir__, 'answers.json'))).fetch(ARGV.last.delete_prefix('repos/{owner}/{repo}/'))
    abort(answer['error']) if answer['error']
    puts JSON.generate(answer)
  RUBY

  def test_runs_the_audit_when_the_median_is_above_three_minutes
    WORKFLOWS.each_key do |app|
      output, _, status = precheck(app => runs([split_run(tests: [100, 175], coverage: 15)] * 5))

      assert_equal 0, status
      assert_includes output, "#{app}: 190s median over the last 5 successful runs of develop, above the 180s limit"
      assert_includes output, 'Tests (3,4) > Coverage'
      assert_includes output, "\nAbove the limit: #{app}\n"
    end
  end

  def test_judges_the_median_of_runs_of_uneven_durations
    output, _, status = precheck(site: runs([90, 220, 180, 210, 200].map { |duration| split_run(tests: [duration]) }))

    assert_equal 0, status
    assert_includes output, 'site: 210s median'
    assert_includes output, '(100s to 230s, runner wait excluded)'
  end

  def test_judges_all_the_comparable_runs_and_not_only_the_latest
    output, error, status = precheck(site: runs(([split_run(tests: [100])] * 5) + ([split_run(tests: [200])] * 5)))

    assert_equal [1, ''], [status, error]
    assert_includes output, 'site: 160s median over the last 10 successful runs'
  end

  def test_accepts_three_minutes_exactly
    output, error, status = precheck(site: runs([split_run(tests: [170, 60])] * 5))

    assert_equal [1, ''], [status, error]
    assert_includes output, 'site: 180s median over the last 5 successful runs of develop, within the 180s limit'
  end

  def test_runs_the_audit_when_a_job_outside_the_tests_is_the_longest
    output, _, status = precheck(siade: runs([split_run(tests: [100], swagger: 200)] * 5))

    assert_equal 0, status
    assert_includes output, 'siade: 200s median'
  end

  def test_skips_when_the_median_is_within_three_minutes_despite_slow_runs
    output, error, status = precheck(site: runs(([split_run(tests: [100])] * 3) + ([split_run(tests: [400])] * 2)))

    assert_equal [1, ''], [status, error]
    assert_includes output, 'site: 110s median over the last 5 successful runs of develop, within the 180s limit'
  end

  def test_leaves_the_wait_for_a_runner_out
    output, error, status = precheck(site: runs([split_run(tests: [100], wait: 600)] * 5))

    assert_equal [1, ''], [status, error]
    assert_includes output, 'site: 110s median'
  end

  def test_leaves_out_the_jobs_the_deployment_does_not_wait_for
    output, error, status = precheck(site: runs([split_run(tests: [100], quality: 900)] * 5))

    assert_equal [1, ''], [status, error]
    assert_includes output, 'site: 110s median'
  end

  def test_ignores_the_runs_made_before_the_jobs_changed
    before = { created_at: STARTED_AT.iso8601, definitions: SINGLE_JOB, jobs: [job('Check Swagger generation', 5, 50), job('Tests', 5, 900)] }
    output, error, status = precheck(site: runs(([split_run(tests: [100])] * 5) + ([before] * 5)))

    assert_equal [1, ''], [status, error]
    assert_includes output, 'site: 110s median over the last 5 successful runs'
  end

  def test_measures_only_the_runs_made_since_the_last_audit_was_merged
    recent = [split_run(tests: [100], created_at: STARTED_AT)] * 5
    former = [split_run(tests: [400], created_at: STARTED_AT - 60)] * 5
    output, error, status = precheck(audits: [-9000, 0, -5000].map { |delay| audit(STARTED_AT + delay) }, site: runs(recent + former))

    assert_equal [1, ''], [status, error]
    assert_includes output, 'site: 110s median over the last 5 successful runs'
  end

  def test_measures_a_branch_whatever_the_audits_merged_since
    output, = precheck('--branch', 'faster', branch: 'faster', audits: [audit(STARTED_AT + 60)], site: runs([split_run(tests: [100])] * 5))

    assert_includes output, 'site: 110s median over the last 5 successful runs of faster'
  end

  def test_reports_an_outage_when_the_search_of_audits_is_incomplete
    output, error, status = precheck(incomplete_search: true, site: runs([split_run(tests: [400])] * 5))

    assert_equal [75, ''], [status, error]
    assert_includes output, 'incomplete search results'
  end

  def test_measures_without_a_verdict_on_too_few_runs
    output, error, status = precheck(site: runs([split_run(tests: [900])] * 4))

    assert_equal [1, ''], [status, error]
    assert_includes output, 'site: 910s median over the last 4 successful runs of develop, no verdict: 5 runs with the current jobs needed'
    refute_includes output, 'above'
  end

  def test_reports_an_outage_when_github_is_down
    [
      'gh: Server Error (HTTP 502)',
      'gh: API rate limit exceeded (HTTP 403)',
      'error connecting to api.github.com',
      'stream error: stream ID 1; CANCEL; received from peer',
    ].each do |message|
      output, error, status = precheck(site: failure(message))

      assert_equal [75, ''], [status, error]
      assert_includes output, message
    end
  end

  def test_runs_the_audit_of_one_app_despite_an_outage_on_the_other
    slow = runs([split_run(tests: [300])] * 5)

    [{ site: slow, siade: failure('HTTP 502') }, { site: failure('HTTP 502'), siade: slow }].each do |apps|
      output, error, status = precheck(**apps)

      assert_equal [0, ''], [status, error]
      assert_includes output, '310s median'
    end
  end

  def test_fails_loudly_when_github_refuses_the_request
    _, error, status = precheck(site: failure('gh: Not Found (HTTP 404)'))

    assert_equal 1, status
    assert_includes error, 'HTTP 404'
  end

  def test_names_the_critical_path_of_the_slowest_run
    fast = split_run(tests: [50], swagger: 190)
    output, = precheck(site: runs(([fast] * 4) + [split_run(tests: [300])]))

    assert_includes output, 'critical path of the slowest run: Tests (1,2) > Coverage (https://example.com/site-4)'
  end

  def test_measures_the_requested_branch
    output, = precheck('--branch', 'feature/faster', branch: 'feature%2Ffaster', site: runs([split_run(tests: [100])] * 5))

    assert_includes output, 'site: 110s median over the last 5 successful runs of feature/faster, within'
  end

  def test_fails_loudly_when_an_awaited_job_is_missing_from_a_run
    incomplete = split_run(tests: [400])
    incomplete[:jobs].reject! { |job| job[:name].start_with?('Tests') }
    _, error, status = precheck(site: runs([incomplete] * 5))

    assert_equal 1, status
    assert_includes error, 'no job named Tests'
  end

  def test_reports_an_outage_when_the_time_given_by_ags_is_over
    output, error, status = precheck(environment: { 'AGS_PRECHECK_DEADLINE' => '1' }, site: runs([split_run(tests: [100])] * 5))

    assert_equal [75, ''], [status, error]
    assert_includes output, 'no answer within the time budget'
  end

  private

  def runs(runs)
    { runs: }
  end

  def audit(merged_at)
    { pull_request: { merged_at: merged_at.iso8601 } }
  end

  def failure(message)
    { error: message }
  end

  def split_run(tests:, coverage: 10, swagger: 50, quality: 20, wait: 5, created_at: STARTED_AT)
    shards = tests.each_with_index.map { |duration, index| job("Tests (#{(index * 2) + 1},#{(index * 2) + 2})", wait, duration) }
    {
      created_at: created_at.iso8601,
      definitions: SPLIT_JOBS,
      jobs: [
        job('Check Swagger generation', wait, swagger),
        *shards,
        job('Coverage', (wait * 2) + tests.max, coverage),
        job('Duplication and complexity', wait, quality),
      ],
    }
  end

  def job(name, start, duration)
    { name:, created_at: STARTED_AT.iso8601, started_at: (STARTED_AT + start).iso8601, completed_at: (STARTED_AT + start + duration).iso8601 }
  end

  def precheck(*arguments, branch: 'develop', environment: {}, audits: [], incomplete_search: false, site: runs([]), siade: runs([]))
    Dir.mktmpdir do |directory|
      File.write(File.join(directory, 'gh'), FAKE_GH, perm: 0o755)
      File.write(File.join(directory, 'answers.json'), JSON.generate({ AUDITS_QUERY => { incomplete_results: incomplete_search, items: audits }, **answers(:site, site, branch), **answers(:siade, siade, branch) }))
      output, errors, status = Open3.capture3({ 'PATH' => "#{directory}:#{ENV.fetch('PATH')}", **environment }, PRECHECK, *arguments)
      [output, errors, status.exitstatus]
    end
  end

  def answers(app, runs, branch)
    list = "actions/workflows/#{WORKFLOWS.fetch(app)}/runs?#{format(RUNS_QUERY, branch)}"
    return { list => runs } if runs.key?(:error)

    runs = runs.fetch(:runs)
    ids = runs.each_index.map { |index| "#{app}-#{index}" }
    {
      list => { workflow_runs: ids.zip(runs).map { |id, run| { id:, created_at: run.fetch(:created_at), head_sha: "sha-#{id}", html_url: "https://example.com/#{id}" } } },
      **ids.zip(runs).to_h { |id, run| ["actions/runs/#{id}/jobs?per_page=100", { jobs: run.fetch(:jobs) }] },
      **ids.zip(runs).to_h { |id, run| ["contents/.github/workflows/#{WORKFLOWS.fetch(app)}?ref=sha-#{id}", workflow(app, run)] },
    }
  end

  def workflow(app, run)
    awaited = run.fetch(:definitions).keys - ['quality', ('tests' if run.fetch(:definitions).key?('coverage'))]
    { content: [JSON.generate({ jobs: { **run.fetch(:definitions), GATES.fetch(app) => { needs: awaited } } })].pack('m') }
  end
end
