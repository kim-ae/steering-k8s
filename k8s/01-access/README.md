## 01 Access
Here we can how the access is configured and how we can access the api server from a k8s cluster.

### Access configuration: cluster, user and context
The configuration file for kubernetes is used to access the api server using the k8s tooling. The file snippet:
```yaml
apiVersion: v1
clusters:
- cluster:
    certificate-authority: /home/escobar/.minikube/ca.crt
    extensions:
    - extension:
        last-update: Wed, 29 May 2024 18:16:26 -03
        provider: minikube.sigs.k8s.io
        version: v1.33.1
      name: cluster_info
    server: https://192.168.49.2:8443
  name: minikube
contexts:
- context:
    cluster: minikube
    extensions:
    - extension:
        last-update: Wed, 15 May 2024 13:59:02 -03
        provider: minikube.sigs.k8s.io
        version: v1.33.1
      name: context_info
    namespace: awesome-system
    user: lian
  name: lian@minikube
- context:
    cluster: minikube
    extensions:
    - extension:
        last-update: Wed, 29 May 2024 18:16:26 -03
        provider: minikube.sigs.k8s.io
        version: v1.33.1
      name: context_info
    namespace: default
    user: minikube
  name: minikube
current-context: kim.escobar@kubility-labs
kind: Config
preferences: {}
users:
- name: lian
  user:
    client-certificate-data: LS0tLS1CRUdJTiBDRVJUSUZJQ0FURS0tLS0tCk1JSUNDRENCOGFBREFnRUNBaEF6QWpWS2pscndWZFMvdmVrbjQwUkRNQTBHQ1NxR1NJYjNEUUVCQ3dVQU1CVXgKRXpBUkJnTlZCQU1UQ20xcGJtbHJkV0psUTBFd0hoY05NalF3TlRFM01UazFOelF3V2hjTk1qUXdOVEU0TVRrMQpOelF3V2pBZU1RMHdDd1lEVlFRS0V3UmxaR2wwTVEwd0N3WURWUVFERXdSc2FXRnVNQ293QlFZREsyVndBeUVBCktIMi9ndEw0REFiRnEvakkyNmkyeW1ybXBMck9BYnN0RUZzRHR3OE16SUNqUmpCRU1CTUdBMVVkSlFRTU1Bb0cKQ0NzR0FRVUZCd01DTUF3R0ExVWRFd0VCL3dRQ01BQXdId1lEVlIwakJCZ3dGb0FVbUJ6bng1c1NERVlLaCtQdApIR0p6eVdqdkdrNHdEUVlKS29aSWh2Y05BUUVMQlFBRGdnRUJBSE1uMDNDTC9QWEdnRTBIV1ZIdEE2ekVVSm1xCnhVdit6TThuVWp1eldOY1R2M1M3cC9JTHh5Y3lNNVJhYjQwSlAydTJ5Q1hWV09WYjF4WURYTEVCUm5WaDdTZ3EKN25sVmowdkYvbEhxbGtRbEZiRElVekNPMzNRQ3lKU1A3djFVNzZFMEFpaEFLTjV3Znl4enpBTHF3V3RXNkdqQQpJWm93ZlNKTU5MdTlPc1E5MW96bmZIM21WSXV1WnUyaDc0MlVBcHhaNjRzNERtbTJZSDIyTGVxTkxFWnlNZFFDCjNTdHVMUUlUK0xhL2dFNitad3ZoYUlSR1dTZDdrSGRySzNLRzR6aElRK0F2VTM5a2thTnFTajZ1eFJ4ajdpSVgKYzhUZ04wVWN6bkdTeUVuNUVDbDlmbnQ1cTVDbDViZStoVnEwcGJYZnhXc3BrcS8zVzFNQ3hrcUVtdTQ9Ci0tLS0tRU5EIENFUlRJRklDQVRFLS0tLS0K
    client-key-data: LS0tLS1CRUdJTiBQUklWQVRFIEtFWS0tLS0tCk1DNENBUUF3QlFZREsyVndCQ0lFSUJCK1oyQ2xJSjVGWlRMU21TS2tXT29BT1VJcTBMUXJhSkJ0NFBaRW1Jb28KLS0tLS1FTkQgUFJJVkFURSBLRVktLS0tLQo=
- name: minikube
  user:
    client-certificate: /home/escobar/.minikube/profiles/minikube/client.crt
    client-key: /home/escobar/.minikube/profiles/minikube/client.key
```
There is 2 users and one cluster, each user has configured its certificate and in the cluster we have the CA configureed together with api server ip/domain. In the context part we can create our contexts connecting users and clusters to be able to access the api server using the proper credentials.
Anyone can configure the config file using the following commands:

1. `kubectl --kubeconfig config.yaml config set-credentials username --client-key user-files/username.key --client-certificate user-files/username.crt --embed-certs=true`
2. `kubectl config set-context username@minikube --cluster=minikube --user=username --namespace=username-namespace --kubeconfig=config.yaml`

Special hint, how to create the certificates and approve it in the cluster:
```shell
# create a key
openssl genpkey -out user-files/user.key -algorithm Ed25519

# Create the CSR
openssl req -new -key user-files/user.key -out user-files/user.csr -subj "/CN=username/O=edit"

#Export as base 64 to a variable
export CSR=$(cat user-files/user.csr | base64 | tr -d "\n")

#Create the certificate request in the cluster 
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

# Approve the certificate request (must be done by someone with proper role to be able to accept it)
kubectl certificate approve username

# Get the certificate to be used in the config file.
kubectl get csr/username -o jsonpath="{.status.certificate}" | base64 -d > user-files/username.crt
```

### Access tooling
The 3 main tooling to access a k8s cluster can be categorized in:
* CLI: kubectl;
* UI: k9s;
* IDE: Lens;
Which one you will use depends on what you would like to do and how fast you are with each tool.
* CLI is a fast way to do something if you already know the commands and if it something that is not that complex or if you want to automate something using the API Server. i.e. delete a pod, get pod configuration, list pods in a namespace, create an automation to check if a specific pod is running...
* k9s is focused on keyboard, in general if you already have the keybindings and proper commands by heart it will be faster than using mouse;
* Lens is a more visual tool, that will give you access to almost everything in the cluster by pointing and clicking, it can have a lot of shortcuts to navigate between related workloads.

Special hint, you might want to note down those 2 special commands from k8s:
```shell
# This will list all the api resources with its related groups apiversion and shortnames
kubectl api-resources

#This will connect directly to api server, and permits to navigate everything through http
kubectl proxy
```