# ezQTL

### Getting Started

#### Install Dependencies
```bash
cd client
npm install
cd ../server
npm install
```

#### Create Configuration File
```bash
cd server
cp config.example.json config.json
# Update config.json with properties specific to your environment
```

#### Start Server
```bash
cd server
npm start
# Server runs on port 3000 by default
```

#### Start Client
```bash
cd client
npm start
# Client runs on port 3000 by default, can specify 3001 or any other port
```

### AWS Deployment

Run **Deploy ezQTL Application** in GitHub Actions and select the target tier.
The workflow retains the `AWS_ACCOUNT_ID` environment secret and existing SSM
parameters under `/analysistools/{tier}/ezqtl`.
Images use `frontend-{tier}-{timestamp}` and `backend-{tier}-{timestamp}` tags,
with matching `frontend-{tier}-latest` and `backend-{tier}-latest` tags.

Both task definitions include a non-essential Datadog FIPS Agent sidecar for
`ddog-gov.com`, using `/analysistools/{tier}/datadog/api_key`. Ensure the existing
task execution role can read/decrypt this parameter, outbound access to Datadog
is available, and the SSM-configured task memory accommodates the additional
256 MiB Agent reservation. Agent logs use the existing web/worker CloudWatch
log groups; application logs continue through FireLens with TLS verification.

Backend and worker containers preload `dd-trace` using their ECS `NODE_OPTIONS`;
local startup commands are unchanged. Service names are `ezqtl-frontend`,
`ezqtl-backend`, and `ezqtl-worker`, with the tier as `env`, the deployment commit
SHA as `version`, and `project:ezqtl` / `team:analysis-tools` tags. ECS resources
also include `ApplicationName: ezqtl`. Existing text log formatting is unchanged;
per-trace log correlation requires structured logging that retains injected
Datadog fields.

See the [Datadog Fargate setup](https://docs.datadoghq.com/integrations/aws-fargate/)
and [Node.js tracing documentation](https://docs.datadoghq.com/tracing/trace_collection/dd_libraries/nodejs/).