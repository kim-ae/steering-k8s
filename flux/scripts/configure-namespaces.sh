#!/bin/bash

cd ~/github/kubility-workshops/workshop-main.flux/
git config pull.rebase true
git config user.email kim.ae09@gmail.com
git config user.name escobar

git pull

cp -rf ~/github/kubility-workshops/workshop-k8s/workshop-main.flux/cluster/minikube/namespaces.kustomization.yaml ~/github/kubility-workshops/workshop-main.flux/cluster/minikube/
cp -rf ~/github/kubility-workshops/workshop-k8s/workshop-main.flux/namespaces/ ~/github/kubility-workshops/workshop-main.flux/

cat ~/github/kubility-workshops/workshop-k8s/scripts/git-repo-credentials.yaml | kubeseal --controller-namespace=infrastructure --format=yaml > ~/github/kubility-workshops/workshop-main.flux/namespaces/minikube/awesome-system/git-repo-credentials.sealed.yaml

git add .
git commit -m "Automated namespaces setup"
git push