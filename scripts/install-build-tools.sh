#!/usr/bin/env bash
set -euo pipefail

HELM_VERSION="v4.2.3"
HELM_SHA256="60a8b1fb6b069ed5ba734634e0d6b3d0f63d31e91242221f52ca34f87bae3303"
KIND_VERSION="v0.27.0"
KIND_SHA256="a6875aaea358acf0ac07786b1a6755d08fd640f4c79b7a2e46681cc13f49a04b"
KUBECTL_VERSION="v1.32.0"
KUBECTL_SHA256="646d58f6d98ee670a71d9cdffbf6625aeea2849d567f214bc43a35f8ccb7bf70"
YQ_VERSION="v4.54.3"
YQ_SHA256="129534601871538efe0ba4c5e62a34fb1d5f469bcb975c4fddeb467d82974973"

install_helm() (
  local workdir
  workdir="$(mktemp -d)"
  trap 'rm -rf "$workdir"' EXIT
  curl -fsSLo "$workdir/helm.tar.gz" \
    "https://get.helm.sh/helm-${HELM_VERSION}-linux-amd64.tar.gz"
  printf '%s  %s\n' "$HELM_SHA256" "$workdir/helm.tar.gz" |
    sha256sum --check --strict
  tar -xzf "$workdir/helm.tar.gz" -C "$workdir"
  sudo install -m 0755 "$workdir/linux-amd64/helm" /usr/local/bin/helm
)

install_kind() (
  local workdir
  workdir="$(mktemp -d)"
  trap 'rm -rf "$workdir"' EXIT
  curl -fsSLo "$workdir/kind" \
    "https://github.com/kubernetes-sigs/kind/releases/download/${KIND_VERSION}/kind-linux-amd64"
  printf '%s  %s\n' "$KIND_SHA256" "$workdir/kind" |
    sha256sum --check --strict
  sudo install -m 0755 "$workdir/kind" /usr/local/bin/kind
)

install_kubectl() (
  local workdir
  workdir="$(mktemp -d)"
  trap 'rm -rf "$workdir"' EXIT
  curl -fsSLo "$workdir/kubectl" \
    "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/amd64/kubectl"
  printf '%s  %s\n' "$KUBECTL_SHA256" "$workdir/kubectl" |
    sha256sum --check --strict
  sudo install -m 0755 "$workdir/kubectl" /usr/local/bin/kubectl
)

install_yq() (
  local workdir
  workdir="$(mktemp -d)"
  trap 'rm -rf "$workdir"' EXIT
  curl -fsSLo "$workdir/yq" \
    "https://github.com/mikefarah/yq/releases/download/${YQ_VERSION}/yq_linux_amd64"
  printf '%s  %s\n' "$YQ_SHA256" "$workdir/yq" |
    sha256sum --check --strict
  sudo install -m 0755 "$workdir/yq" /usr/local/bin/yq
)

if [ "$#" -eq 0 ]; then
  echo "usage: $0 tool [tool...]" >&2
  echo "tools: helm kind kubectl yq" >&2
  exit 1
fi

for tool in "$@"; do
  case "$tool" in
    helm) install_helm ;;
    kind) install_kind ;;
    kubectl) install_kubectl ;;
    yq) install_yq ;;
    *)
      echo "unknown tool: $tool" >&2
      exit 1
      ;;
  esac
done
