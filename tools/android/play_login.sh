#!/bin/bash
# Run once by the owner in Google Cloud Shell (https://shell.cloud.google.com): lets the workflow "Google Play bundle" of this
# repository, on main and nobody else, act as a helper account that may upload the app. No key or password is made: Google
# checks who is asking each time. It prints one line for GitHub, which is no secret. Safe to run again.
set -euo pipefail
export CLOUDSDK_CORE_DISABLE_PROMPTS=1

set_up() {
REPO=WeiKhjan/kampung-melaka REPO_ID=1512454161 OWNER_ID=208180793
P=$(gcloud projects list --filter='labels.kampung=play' --format='value(projectId)' 2> /dev/null | head -1 || true)
if [ -z "$P" ]; then
	P="kampung-play-$(printf '%05d' $RANDOM)$((RANDOM % 10))"
	gcloud projects create "$P" --name="Kampung Play upload" --labels=kampung=play
fi
echo "Google Cloud project: $P"
gcloud services enable androidpublisher.googleapis.com iam.googleapis.com iamcredentials.googleapis.com sts.googleapis.com --project="$P"
N=$(gcloud projects describe "$P" --format='value(projectNumber)')
MAIL="kampung-upload@$P.iam.gserviceaccount.com"
gcloud iam service-accounts describe "$MAIL" --project="$P" > /dev/null 2>&1 ||
	gcloud iam service-accounts create kampung-upload --display-name="Kampung Malaysia upload" --project="$P"
gcloud iam workload-identity-pools describe github --location=global --project="$P" > /dev/null 2>&1 ||
	gcloud iam workload-identity-pools create github --location=global --display-name=GitHub --project="$P"
WHO="assertion.repository_id=='$REPO_ID' && assertion.repository_owner_id=='$OWNER_ID' && assertion.workflow_ref=='$REPO/.github/workflows/google-play.yml@refs/heads/main'"
gcloud iam workload-identity-pools providers describe kampung --workload-identity-pool=github --location=global --project="$P" > /dev/null 2>&1 ||
	gcloud iam workload-identity-pools providers create-oidc kampung --workload-identity-pool=github --location=global --project="$P" \
		--issuer-uri=https://token.actions.githubusercontent.com \
		--attribute-mapping="google.subject=assertion.sub,attribute.repository_id=assertion.repository_id" --attribute-condition="$WHO"
for k in 1 2 3 4 5 6; do   # (a new account is not known everywhere at once)
	gcloud iam service-accounts add-iam-policy-binding "$MAIL" --project="$P" --role=roles/iam.workloadIdentityUser --condition=None \
		--member="principalSet://iam.googleapis.com/projects/$N/locations/global/workloadIdentityPools/github/attribute.repository_id/$REPO_ID" > /dev/null && break
	[ $k = 6 ] && exit 1
	sleep 10
done
echo
echo "================ DONE ================"
echo "1. The helper account to invite in Play Console (Users and permissions):"
echo "   $MAIL"
echo "2. The value of GOOGLE_PLAY_LOGIN in GitHub (Settings > Secrets and variables > Actions > Variables):"
echo "   $N/$MAIL"
}

set_up < /dev/null   # (read whole before it begins: piped from curl, a command could swallow the rest)
