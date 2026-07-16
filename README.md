# Public Sector Zero Trust Palette Packs

This repository contains a starter catalog of Spectro Cloud Palette packs aligned to Zero Trust Architecture (ZTA). The catalog is designed for U.S. public-sector environments, but the controls are intentionally generic enough for any Kubernetes platform team.

The catalog follows the five CISA and OMB zero trust pillars:

- Identity
- Devices
- Networks
- Applications and Workloads
- Data

It also calls out the cross-cutting themes that should wrap every deployment: visibility and analytics, automation and orchestration, and governance.

## Pack Catalog

| Pack | ZTA Pillar | Primary Control | Runtime Requirement |
| --- | --- | --- | --- |
| `kyverno` | Shared platform dependency | Installs the Kyverno policy engine used by the ZTA guardrail packs. | Kubernetes 1.25+ |
| `zta-identity-guardrails` | Identity | Requires explicit service accounts and service account token opt-out. | Kyverno |
| `zta-device-posture-guardrails` | Devices | Applies Kubernetes Pod Security posture controls. | Kyverno |
| `zta-network-microsegmentation` | Networks | Creates default-deny and allow-list `NetworkPolicy` resources. | NetworkPolicy-capable CNI |
| `zta-workload-hardening` | Applications and Workloads | Requires resource boundaries and explicit image tags. | Kyverno |
| `zta-data-protection-guardrails` | Data | Requires data classification and owner labels on Secrets and PVCs. | Kyverno |
| `istio-namespace-injection` | Networks, Applications and Workloads | Toggles namespace enrollment into Istio sidecar injection. | Istio, when injection is enabled |

Each pack contains:

- `pack.json`
- `values.yaml`
- `presets.yaml`
- `logo.png`
- `README.md`
- A Helm chart under `charts/<pack-name>`

## Recommended Adoption Flow

1. Install the `kyverno` pack first.
2. Start with all Kyverno-backed ZTA packs in `Audit` mode.
3. Use the network pack in a non-production namespace to discover required traffic flows.
4. Add exceptions and namespace allow lists where mission systems need them.
5. Move guardrails from `Audit` to `Enforce` per namespace, team, or environment.
6. Keep data classification and owner labels mandatory before enforcing more disruptive controls such as immutable Secrets.

## Build

Build all packs:

```sh
sh scripts/build-spectro-pack.sh
```

Build one pack:

```sh
sh scripts/build-spectro-pack.sh zta-network-microsegmentation
```

Archives are written to:

```text
dist/spectro-packs/
```

## Publish OCI Artifacts to GHCR

The repository includes a GitHub Actions workflow at `.github/workflows/publish-helm-oci.yml`.

The workflow:

- Runs on manual dispatch and version tags matching `v*`.
- Lints every chart under `charts/`.
- Packages each chart into `dist/helm-charts/`.
- Builds each Palette pack archive into `dist/spectro-packs/`.
- Logs in to `ghcr.io` with `GITHUB_TOKEN`.
- Pushes the chart packages as OCI Helm charts to:

```text
oci://ghcr.io/millerjem/zero-trust-palette-packs/charts
```

- Pushes the Palette pack archives as OCI artifacts to:

```text
ghcr.io/millerjem/zero-trust-palette-packs/packs
```

- Pushes the Palette pack archives to the VerteX-compatible ECR OCI pack path:

```text
103448924380.dkr.ecr.us-gov-east-1.amazonaws.com/zero-trust-palette-packs/spectro-packs/archive
```

The ECR publish step requires GitHub Actions secrets named `ECR_AWS_ACCESS_KEY_ID` and `ECR_AWS_SECRET_ACCESS_KEY`. If those secrets are not configured, the workflow still publishes GHCR artifacts and skips the ECR update.

- Optionally updates the static GitHub Pages chart repository at:

```text
https://millerjem.github.io/zta
```

The GitHub Pages update requires a repository secret named `PAGES_REPO_TOKEN` with write access to `millerjem/millerjem.github.io`. Without that secret, the workflow still publishes GHCR artifacts and skips the Pages update.

Example pull command after publishing:

```sh
helm pull oci://ghcr.io/millerjem/zero-trust-palette-packs/charts/zta-network-microsegmentation --version 0.1.1
```

Example pack archive pull command after publishing:

```sh
oras pull ghcr.io/millerjem/zero-trust-palette-packs/packs/zta-network-microsegmentation:0.1.1
```

Example ECR pack archive pull command:

```sh
oras pull 103448924380.dkr.ecr.us-gov-east-1.amazonaws.com/zero-trust-palette-packs/spectro-packs/archive/zta-network-microsegmentation:0.1.1
oras pull 103448924380.dkr.ecr.us-gov-east-1.amazonaws.com/zero-trust-palette-packs/spectro-packs/archive/kyverno:1.18.2
```

For Palette VerteX, add the ECR registry as an OCI pack registry:

```text
Endpoint: 103448924380.dkr.ecr.us-gov-east-1.amazonaws.com
Base Content Path: zero-trust-palette-packs
```

## Set Up an AWS ECR OCI Pack Registry for VerteX

Use this runbook to create a private Amazon ECR registry path for Palette or VerteX OCI pack archives. It creates one ECR repository per pack under a shared base content path, adds a publisher user for CI or local release automation, and adds a read-only user for the VerteX web console.

The working values for this repository are:

```sh
export AWS_REGION=us-gov-east-1
export AWS_ACCOUNT_ID=103448924380
export AWS_PARTITION=aws-us-gov
export ECR_REGISTRY="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
export BASE_CONTENT_PATH=zero-trust-palette-packs
export PACK_NAMESPACE="${BASE_CONTENT_PATH}/spectro-packs/archive"
export PACK_VERSION=0.1.1
```

The ZTA guardrail packs currently use version `0.1.1`. The Kyverno dependency pack uses version `1.18.2`, matching the upstream Kyverno app version.

For a commercial AWS account, use `AWS_PARTITION=aws` and a commercial region such as `us-east-1`.

If you are setting this up in a different account, derive the account and partition from the current AWS identity:

```sh
export AWS_REGION=us-gov-east-1
export AWS_ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
export AWS_PARTITION="$(aws sts get-caller-identity --query Arn --output text | awk -F: '{print $2}')"
export ECR_REGISTRY="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
export BASE_CONTENT_PATH=zero-trust-palette-packs
export PACK_NAMESPACE="${BASE_CONTENT_PATH}/spectro-packs/archive"
export PACK_VERSION=0.1.1
```

Create the ECR repositories:

```sh
for pack_dir in packs/*; do
  [ -d "$pack_dir" ] || continue
  pack_name="$(basename "$pack_dir")"
  repo_name="${PACK_NAMESPACE}/${pack_name}"

  aws ecr describe-repositories \
    --region "$AWS_REGION" \
    --repository-names "$repo_name" >/dev/null 2>&1 \
    || aws ecr create-repository \
      --region "$AWS_REGION" \
      --repository-name "$repo_name" \
      --image-tag-mutability MUTABLE >/dev/null
done
```

Create a publisher IAM user for CI or local publishing:

```sh
aws iam create-user --user-name zero-trust-packs-ecr-publisher
```

Create `publisher-ecr-policy.json`:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "AuthenticateToEcr",
      "Effect": "Allow",
      "Action": "ecr:GetAuthorizationToken",
      "Resource": "*"
    },
    {
      "Sid": "CreateAndDiscoverPackRepositories",
      "Effect": "Allow",
      "Action": [
        "ecr:CreateRepository",
        "ecr:DescribeRepositories"
      ],
      "Resource": "arn:aws-us-gov:ecr:us-gov-east-1:103448924380:repository/zero-trust-palette-packs/spectro-packs/archive/*"
    },
    {
      "Sid": "PushPackArtifacts",
      "Effect": "Allow",
      "Action": [
        "ecr:BatchCheckLayerAvailability",
        "ecr:CompleteLayerUpload",
        "ecr:DescribeImages",
        "ecr:InitiateLayerUpload",
        "ecr:PutImage",
        "ecr:UploadLayerPart"
      ],
      "Resource": "arn:aws-us-gov:ecr:us-gov-east-1:103448924380:repository/zero-trust-palette-packs/spectro-packs/archive/*"
    }
  ]
}
```

For another account, replace the `Resource` ARNs with:

```text
arn:${AWS_PARTITION}:ecr:${AWS_REGION}:${AWS_ACCOUNT_ID}:repository/${PACK_NAMESPACE}/*
```

Attach the publisher policy and create an access key:

```sh
aws iam put-user-policy \
  --user-name zero-trust-packs-ecr-publisher \
  --policy-name PublishZeroTrustPalettePacksToEcr \
  --policy-document file://publisher-ecr-policy.json

aws iam create-access-key \
  --user-name zero-trust-packs-ecr-publisher \
  > zero-trust-packs-ecr-publisher-access-key.json
```

Add the publisher key to this repository if you want GitHub Actions to publish to ECR:

```sh
jq -r '.AccessKey.AccessKeyId' zero-trust-packs-ecr-publisher-access-key.json \
  | gh secret set ECR_AWS_ACCESS_KEY_ID

jq -r '.AccessKey.SecretAccessKey' zero-trust-packs-ecr-publisher-access-key.json \
  | gh secret set ECR_AWS_SECRET_ACCESS_KEY
```

Create the VerteX read-only IAM user:

```sh
aws iam create-user --user-name vertex-zta-pack-reader
```

Create `vertex-reader-ecr-policy.json`:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "AuthenticateToEcr",
      "Effect": "Allow",
      "Action": "ecr:GetAuthorizationToken",
      "Resource": "*"
    },
    {
      "Sid": "DiscoverRepositoriesForVertexValidation",
      "Effect": "Allow",
      "Action": "ecr:DescribeRepositories",
      "Resource": "arn:aws-us-gov:ecr:us-gov-east-1:103448924380:repository/*"
    },
    {
      "Sid": "ReadZeroTrustPackArtifacts",
      "Effect": "Allow",
      "Action": [
        "ecr:BatchCheckLayerAvailability",
        "ecr:BatchGetImage",
        "ecr:DescribeImages",
        "ecr:GetDownloadUrlForLayer",
        "ecr:ListImages"
      ],
      "Resource": "arn:aws-us-gov:ecr:us-gov-east-1:103448924380:repository/zero-trust-palette-packs/spectro-packs/archive/*"
    }
  ]
}
```

The broad `ecr:DescribeRepositories` permission is intentional. VerteX validates ECR registry details by discovering repositories with a `repository/*` resource. Pull access remains scoped to the ZTA pack repositories.

Attach the reader policy and create the long-lived access key for the VerteX web console:

```sh
aws iam put-user-policy \
  --user-name vertex-zta-pack-reader \
  --policy-name ReadZeroTrustPalettePacksEcr \
  --policy-document file://vertex-reader-ecr-policy.json

aws iam create-access-key \
  --user-name vertex-zta-pack-reader \
  > vertex-zta-pack-reader-access-key.json
```

Store the generated access keys somewhere controlled, rotate them regularly, and delete any unused keys. IAM access key secrets are only returned at creation time.

Build and push the pack archives manually:

```sh
sh scripts/build-spectro-pack.sh --all

aws ecr get-login-password --region "$AWS_REGION" \
  | oras login --username AWS --password-stdin "$ECR_REGISTRY"

for package in dist/spectro-packs/*.tar.gz; do
  pack_file="$(basename "$package")"
  pack_ref="${pack_file%.tar.gz}"
  pack_name="$(printf '%s\n' "$pack_ref" | sed -E 's/-[0-9]+\.[0-9]+\.[0-9]+.*$//')"
  pack_version="$(printf '%s\n' "$pack_ref" | sed -E 's/^.*-([0-9]+\.[0-9]+\.[0-9]+.*)$/\1/')"
  repo_name="${PACK_NAMESPACE}/${pack_name}"

  oras push "${ECR_REGISTRY}/${repo_name}:${pack_version}" "$package"
done
```

Validate the reader user before adding the registry to VerteX:

```sh
export AWS_ACCESS_KEY_ID="$(jq -r '.AccessKey.AccessKeyId' vertex-zta-pack-reader-access-key.json)"
export AWS_SECRET_ACCESS_KEY="$(jq -r '.AccessKey.SecretAccessKey' vertex-zta-pack-reader-access-key.json)"
unset AWS_SESSION_TOKEN AWS_PROFILE

aws sts get-caller-identity --region "$AWS_REGION"
aws ecr describe-repositories --region "$AWS_REGION" --max-results 5
aws ecr describe-images \
  --region "$AWS_REGION" \
  --repository-name "${PACK_NAMESPACE}/zta-network-microsegmentation" \
  --image-ids imageTag="$PACK_VERSION"

aws ecr get-login-password --region "$AWS_REGION" \
  | oras login --username AWS --password-stdin "$ECR_REGISTRY"

oras pull "${ECR_REGISTRY}/${PACK_NAMESPACE}/zta-network-microsegmentation:${PACK_VERSION}"
```

In the VerteX web console, add an ECR OCI pack registry with:

```text
Endpoint: 103448924380.dkr.ecr.us-gov-east-1.amazonaws.com
Base Content Path: zero-trust-palette-packs
Access Key: <AccessKeyId from vertex-zta-pack-reader-access-key.json>
Secret Key: <SecretAccessKey from vertex-zta-pack-reader-access-key.json>
```

For another AWS account, replace the endpoint with:

```text
<account-id>.dkr.ecr.<region>.amazonaws.com
```

AWS references:

- [Amazon ECR identity-based policy examples](https://docs.aws.amazon.com/AmazonECR/latest/userguide/security_iam_id-based-policy-examples.html)
- [Private repository policies in Amazon ECR](https://docs.aws.amazon.com/AmazonECR/latest/userguide/repository-policies.html)
- [Create an ECR repository with the AWS CLI](https://docs.aws.amazon.com/AmazonECR/latest/userguide/example_ecr_CreateRepository_section.html)
- [Push OCI artifacts to Amazon ECR](https://docs.aws.amazon.com/AmazonECR/latest/userguide/push-oci-artifact.html)

Example static Helm repository usage:

```sh
helm repo add zta https://millerjem.github.io/zta
helm pull zta/zta-network-microsegmentation --version 0.1.1
```

GHCR packages are linked back to this public repository with OCI source annotations. If GitHub creates a package as private, change the package visibility once in GitHub under the package's settings: **Danger Zone** > **Change visibility** > **Public**. GitHub warns that a public package cannot be made private again.

## Public-Sector Alignment

These packs are not a complete ZTA program or an authorization package. They are reusable Kubernetes control building blocks that map to public-sector ZTA expectations:

- OMB M-22-09 organizes federal zero trust goals around Identity, Devices, Networks, Applications and Workloads, and Data.
- CISA's Zero Trust Maturity Model uses the same five pillars and adds visibility and analytics, automation and orchestration, and governance as cross-cutting capabilities.
- NIST SP 800-207 frames ZTA around continuous evaluation, policy decision points, and policy enforcement points.

## Publishing

After building, push each archive to an OCI registry path compatible with Palette custom packs. The `name` and `version` in each `pack.json` must match the archive tag used when publishing.
