ssh-keygen -t ed25519 -q -f ./identity -C fluxcd@fluxcd
ssh-keyscan github.com > ./known_hosts
kubectl create secret generic git-repo-credentials -n awesome-system --from-file=./identity --from-file=./identity.pub --from-file=./known_hosts --dry-run=client -o yaml > git-repo-credentials.yaml