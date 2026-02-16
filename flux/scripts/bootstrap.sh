#!/bin/bash

export GITHUB_TOKEN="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"

minikube start

curl -H "Authorization: token ${GITHUB_TOKEN}" --data '{"name":"workshop-main.flux"}' https://api.github.com/user/repos

flux34 bootstrap github \
          --owner=kim-ae \
          --repository=workshop-main.flux \
          --private=false \
          --personal=true \
          --path=/cluster/minikube \
          --components-extra='image-reflector-controller,image-automation-controller' \
          -v v2.3.0

curl -H "Authorization: token ${GITHUB_TOKEN}" --data '{"name":"tenant-app.flux-config"}' https://api.github.com/user/repos

cd ~/github/kubility-workshops/

git clone git@github.com:kim-ae/awesome-system.flux-config.git
git clone git@github.com:kim-ae/workshop-main.flux.git

cd ~/github/kubility-workshops/workshop-k8s/scripts/

# create a key
openssl genpkey -out user-files/lian.key -algorithm Ed25519

# Create the CSR
openssl req -new -key user-files/lian.key -out user-files/lian.csr -subj "/CN=lian/O=edit"

export CSR=$(cat user-files/lian.csr | base64 | tr -d "\n")

cat <<EOF | kubectl apply -f -
apiVersion: certificates.k8s.io/v1
kind: CertificateSigningRequest
metadata:
  name: lian
spec:
  request: ${CSR}
  signerName: kubernetes.io/kube-apiserver-client
  expirationSeconds: 86400  # one day
  usages:
  - client auth
EOF

kubectl certificate approve lian

kubectl get csr/lian -o jsonpath="{.status.certificate}" | base64 -d > user-files/lian.crt

kubectl --kubeconfig ~/.kube/config config set-credentials lian --client-key user-files/lian.key --client-certificate user-files/lian.crt --embed-certs=true

# sudo su -c "echo \"10.100.83.220 example.kimae.com sigma-example.kimae.com alpha-example.kimae.com\" >> /etc/hosts"
