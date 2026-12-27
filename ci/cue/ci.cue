package ci

import (
	"github.com/pyrlyn/ci/pipeline"
	shared "github.com/pyrlyn/ci/steps"
)

// The macOS tests and the SonarCloud scan run side by side; a failed job stops the other.
// A pull request starts this once, when it is opened or marked ready for review; drafts and later
// pushes start nothing. Comment `/ci` or `run ci` on the pull request to run it for the last commit
// (ci-command.yml). GitHub does not count such a run on the pull request, so `manual-result` copies
// its result to the commit.
workflows: ci: {
	name: "CI"
	on: {
		pull_request: types: pipeline.#PullRequestTypes
		push: branches:      ["main"]
		workflow_dispatch: null
	}
	concurrency: pipeline.#Concurrency & {#push: "ref", "cancel-in-progress": "${{ github.event_name != 'push' }}"}
	permissions: contents: "read"
	jobs: {
		workflows: pipeline.#Generated & {#stopRun: true}
		test: {
			// Org variable MACOS_CI_DISABLED=true skips this macOS job.
			if:                "vars.MACOS_CI_DISABLED != 'true' && (github.event_name != 'pull_request' || !github.event.pull_request.draft)"
			"timeout-minutes": 60
			permissions: {
				contents: "read"
				actions:  "write" // stop the run when this job fails
			}
			"runs-on": "macos-latest"
			steps: [{
				uses: shared.#Actions.checkout.ref
				with: "persist-credentials": false
			}, {
				name: "tests skipped (SKIP_CI_TESTS)"
				if:   "vars.SKIP_CI_TESTS == 'true' || env.SKIP_CI_TESTS == 'true'"
				run:  #"echo "::notice title=SKIP_CI_TESTS::tests skipped by SKIP_CI_TESTS""#
			}, {
				name: "Test"
				if:   "vars.SKIP_CI_TESTS != 'true' && env.SKIP_CI_TESTS != 'true'"
				run:  "swift test"
			}, {
				name: "Build"
				run:  "swift build && swift build -c release"
			}, {
				if:   "failure()"
				uses: pipeline.#Uses.stopRun
			}]
		}

		// Skips drafts by its own condition.
		sonar: {
			permissions: {
				contents: "read"
				actions:  "write"
			}
			uses: "./.github/workflows/sonarcloud.yml"
			secrets: SONAR_TOKEN: "${{ secrets.SONAR_TOKEN }}"
		}
		"manual-result": pipeline.#ManualResult & {needs: ["workflows", "test", "sonar"]}
	}
}
