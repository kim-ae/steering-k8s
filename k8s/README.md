# Initial setup
In order to have the minimal setup to try the manifests you need to have:
1. Docker installed;
2. kubectl installed;
3. helm installed;
4. minikube installed;
5. Execute the following commands to start the cluster and setup the labels:
   ```shell
    minikube start --nodes 4 -p minikube-multinode --cni calico
    kubectl taint nodes minikube-multinode-m02 app=special:NoSchedule
    kubectl taint nodes minikube-multinode-m04 app=special:NoSchedule
    kubectl label node minikube-multinode-m02 cpu=high
    kubectl label node minikube-multinode-m02 app-type=special
    kubectl label node minikube-multinode-m04 app-type=special
   ```
6. Execute the following commands to install some additional resources in the cluster:
   ```shell
    helm repo add sealed-secrets https://bitnami-labs.github.io/sealed-secrets
    helm install sealed-secrets -n kube-system --set-string fullnameOverride=sealed-secrets-controller sealed-secrets/sealed-secrets
    kubectl create namespace other-namespace
    kubectl apply -f 00-setup/aawesome-test-tools.yaml
    minikube addons enable ingress -p minikube-multinode 
   ```

## Some additional useful commands
```shell
# enable a tunnel to ingress service to be able to access it 
minikube service ingress-nginx-controller --url -p minikube-multinode 

# enable a tunnel to nodeport service to be able to access it 
minikube service service-nodeport --url -p minikube-multinode 

# drain a de (drain and cordon)
kubectl drain minikube-multinode-m02 --force --ignore-daemonsets --delete-emptydir-data

# uncordon a node
kubectl uncordon minikube-multinode-m02 

# taint a node
kubectl taint nodes minikube-multinode-m02 app=special:NoSchedule

# remove label from a node
k label node minikube-multinode-m05 app-type-
```