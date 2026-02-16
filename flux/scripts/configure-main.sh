#!/bin/bash

cd ~/github/kubility-workshops/workshop-main.flux/
git config pull.rebase true
git config user.email kim.ae09@gmail.com
git config user.name escobar

git pull

cp -rf ~/github/kubility-workshops/workshop-k8s/workshop-main.flux/cluster/minikube/infrastructure.kustomization.yaml ~/github/kubility-workshops/workshop-main.flux/cluster/minikube/
cp -rf ~/github/kubility-workshops/workshop-k8s/workshop-main.flux/infrastructure/ ~/github/kubility-workshops/workshop-main.flux/

git add .
git commit -m "Automated initial setup"
git push

#minikube tunnel

#echo "$!" > minikube-tunnel.pid