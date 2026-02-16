minikube start --nodes 4 -p minikube-multinode --cni calico
k taint nodes minikube-multinode-m02 app=special:NoSchedule
k taint nodes minikube-multinode-m04 app=special:NoSchedule
k label node minikube-multinode-m02 cpu=high
k label node minikube-multinode-m02 app-type=special
k label node minikube-multinode-m04 app-type=special
helm repo add sealed-secrets https://bitnami-labs.github.io/sealed-secrets
helm install sealed-secrets -n kube-system --set-string fullnameOverride=sealed-secrets-controller sealed-secrets/sealed-secrets
k create namespace other-namespace
k apply -f aawesome-test-tools.yaml

minikube addons enable ingress -p minikube-multinode 
minikube service ingress-nginx-controller --url -p minikube-multinode 

minikube service service-nodeport --url -p minikube-multinode 

k drain minikube-multinode-m02 --force --ignore-daemonsets --delete-emptydir-data

k uncordon minikube-multinode-m02 

k taint nodes minikube-multinode-m02 app=special:NoSchedule

k label node minikube-multinode-m04 app-type-