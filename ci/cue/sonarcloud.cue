package ci

import (
	"github.com/pyrlyn/ci/pipeline"
	shared "github.com/pyrlyn/ci/steps"
)

// Called by ci.yml on pull requests and pushes to main.
workflows: sonarcloud: {
	name: "SonarCloud"
	on: {
		workflow_call: secrets: SONAR_TOKEN: required: false // empty for forks, where the scan is skipped
		workflow_dispatch: null
	}
	permissions: contents: "read"
	concurrency: {
		group:                "sonar-${{ github.event.pull_request.number || github.ref }}"
		"cancel-in-progress": "${{ github.event_name == 'pull_request' }}"
	}
	jobs: analysis: {
		// Fork and Dependabot PRs do not receive the organization token. Never use pull_request_target.
		if:                "github.actor != 'dependabot[bot]' && (github.event_name != 'pull_request' || (github.event.pull_request.head.repo.full_name == github.repository && github.event.pull_request.user.login != 'dependabot[bot]' && !github.event.pull_request.draft))"
		"runs-on":         "ubuntu-latest"
		"timeout-minutes": 20
		permissions: {
			contents: "read"
			actions:  "write" // stop the run when this job fails
		}
		steps: [{
			uses: shared.#Actions.checkout.ref
			with: {
				"fetch-depth":         0
				"persist-credentials": false
			}
		}, {
			name: "SonarCloud scan"
			uses: shared.#Actions.sonar.ref
			env: SONAR_TOKEN: "${{ secrets.SONAR_TOKEN }}"
		}, {
			if:   "failure()"
			uses: pipeline.#Uses.stopRun
		}]
	}
}
