#!/bin/bash

export GITHUB_TOKEN="<PAT>"

minikube delete

rm -rf ~/github/kubility-workshops/awesome-system.flux-config
rm -rf ~/github/kubility-workshops/workshop-main.flux

curl -L \
  -X DELETE \
  -H "Accept: application/vnd.github+json" \
  -H "Authorization: token ${GITHUB_TOKEN}" \
  -H "X-GitHub-Api-Version: ${date}" \
  https://api.github.com/repos/kim-ae/workshop-main.flux

curl -L \
  -X DELETE \
  -H "Accept: application/vnd.github+json" \
  -H "Authorization: token ${GITHUB_TOKEN}" \
  -H "X-GitHub-Api-Version: ${date}" \
  https://api.github.com/repos/kim-ae/awesome-system.flux-config