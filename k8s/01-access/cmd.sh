# create a key
openssl genpkey -out user-files/user.key -algorithm Ed25519

# Create the CSR
openssl req -new -key user-files/user.key -out user-files/user.csr -subj "/CN=username/O=edit"

export CSR=$(cat user-files/user.csr | base64 | tr -d "\n")

cat <<EOF | kubectl apply -f -
apiVersion: certificates.k8s.io/v1
kind: CertificateSigningRequest
metadata:
  name: username
spec:
  request: ${CSR}
  signerName: kubernetes.io/kube-apiserver-client
  expirationSeconds: 86400  # one day
  usages:
  - client auth
EOF

kubectl certificate approve username

kubectl get csr/username -o jsonpath="{.status.certificate}" | base64 -d > user-files/username.crt

kubectl --kubeconfig config.yaml config set-credentials username --client-key user-files/username.key --client-certificate user-files/username.crt --embed-certs=true

kubectl config set-context username@minikube --cluster=minikube --user=username --namespace=username-namespace --kubeconfig=config.yaml

kubectl api-resources

kubectl proxy
