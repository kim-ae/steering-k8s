# 03 Configuration

## Configmaps
This resources are used mainly to store static configuration that can change per environment, or need to be flexible without releasing a new application version. The 2 main use cases are:
* Configuration files or files used inside the workload;
* Literals, generally used as environment variables;

16-confimap.yaml
```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: start-script
data:
  entrypoint.sh: |-
    while true
    do 
      echo "This is CM_ENV_VAR: ${CM_ENV_VAR}"
      sleep 10
    done
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: env-var
data:
  CM_ENV_VAR: "foo"
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: configuration
  labels:
    app.kubernetes.io/instance: configuration
spec:
  replicas: 1
  selector:
    matchLabels:
      app.kubernetes.io/name: configuration
  template:
    metadata:
      labels:
        app.kubernetes.io/name: configuration
        app: configuration
    spec:
      securityContext:
        fsGroup: 41808
        runAsUser: 101
        runAsGroup: 101
        runAsNonRoot: true
      volumes:
        - name: temp
          emptyDir: {}
        - name: script
          configMap:
            name: start-script
      containers:
        - name: generate-logs
          image: busybox:1.28
          command:
            - "/bin/sh"
            - "/mnt/scripts/entrypoint.sh"
          volumeMounts:
            - mountPath: /tmp
              name: temp
            - mountPath: /mnt/scripts
              name: script
              readOnly: true
          ports: # exposed ports (the names are good for binding)
            - name: health
              containerPort: 9090
            - name: app
              containerPort: 8080
          envFrom:
            - configMapRef:
                name: env-var
          resources:
            limits:
              memory: 128Mi
            requests:
              cpu: 100m
              memory: 128Mi
          securityContext:
            #allowPrivilegeEscalation: false
            #privileged: false
            readOnlyRootFilesystem: true
            capabilities:
              drop:
                - ALL
```
## Secrets
Besides static files applications quite often needs some data that must be hidden, and for that there is the resources called secrets. The secrets are not encrypted, they are just encoded with base64 encoding, unless there are restrictive access to the secrets everyone that has access to it will be able to see the information.

17-secret-file.yaml
```yaml
apiVersion: v1
kind: Secret
metadata:
  name: secret-files
type: Opaque
data:
  # decode with: $ echo "dGhpcyBpcyBzb21lIHNlY3JldCBmaWxlCndpdGggc2VjcmV0IHN0dWZm" | base64 -d
  my-secret-file.txt: dGhpcyBpcyBzb21lIHNlY3JldCBmaWxlCndpdGggc2VjcmV0IHN0dWZm
```

17-secret-values.yaml
```yaml
apiVersion: v1
kind: Secret
metadata:
  name: secret-values
type: Opaque
data:
  # decode with: $ echo "cGFzczEyMzQ1Ngo=" | base64 -d
  PASSWORD: cGFzczEyMzQ1Ngo= #pass123456
```

17-secrets.yaml
```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: secret-start-script
data:
  entrypoint.sh: |-
    while true
    do 
      echo "This is PASSWORD: ${PASSWORD}"
      echo "This is secret file: "
      cat /mnt/hidden-files/my-secret-file.txt
      echo ""
      sleep 10
    done
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: secret
  labels:
    app.kubernetes.io/instance: secret
spec:
  replicas: 1
  selector:
    matchLabels:
      app.kubernetes.io/name: secret
  template:
    metadata:
      labels:
        app.kubernetes.io/name: secret
        app: secret
    spec:
      volumes:
        - name: script
          configMap:
            name: secret-start-script
        - name: secret-file
          secret:
            secretName: secret-files
      containers:
        - name: generate-logs
          image: busybox:1.28
          command:
            - "/bin/sh"
            - "/mnt/scripts/entrypoint.sh"
          volumeMounts:
            - mountPath: /mnt/scripts
              name: script
              readOnly: true
            - mountPath: /mnt/hidden-files
              name: secret-file
          envFrom:
            - secretRef:
                name: secret-values
```

### SealedSecrets

To fix the security issue there is some way to make sure that this kind of information will not be readable at rest (for example whenever needs to be versioned). It is possible to use [sealed secrets](https://github.com/bitnami-labs/sealed-secrets), to be able to send encrypted data to the cluster and a special controller will read it and decrypt it for application consumption.
Selaed secrets must be installed in the cluster, on this example we have used helm to do it:
```shell
helm repo add sealed-secrets https://bitnami-labs.github.io/sealed-secrets
helm install sealed-secrets -n kube-system --set-string fullnameOverride=sealed-secrets-controller sealed-secrets/sealed-secrets
```

After installed it is possible to use the following commands to encrypt secrets:
```shell
cat 17-secret-values.yaml | kubeseal --format=yaml > 17-secret-values.sealed.yaml
cat 17-secret-file.yaml | kubeseal --format=yaml > 17-secret-file.sealed.yaml
```

17-secert-files.yaml
```yaml
apiVersion: bitnami.com/v1alpha1
kind: SealedSecret
metadata:
  creationTimestamp: null
  name: secret-files
  namespace: default
spec:
  encryptedData:
    my-secret-file.txt: AgA9aYGuCwqhfOJ95XCPbaBmJQrn0Loe9cKVaTElXa7HEGEQar8nkxTxLHYN1wkvdmDMB3oLBdUl9ks8uE+Ze3vkkBN+8veLCrCUrVrR/9It5RIlQzMN16VRZd+L8ML87XUcAZc6C0/7kkr8UcjxxBanI/aZosWjq9o0PWvTQ5tXnTcG5VJTzQ7s/5MXe7hKshaPhxlEoATR/rbUUOpXMUEplGWHXQ+mBbsZGVaful2Uw8I8RV+xWX6ll0xjKGkuUTx7t01GSSyefvPsfNIWCHFy0r2nYVqSgRkorlOkCGVOAaCf9veClqOkjuFtWoIVVW7IqOEAcCcc3YMaYPHfzCKq8N4uQZhtQ673yu2Sgl01oOuZOGSIeJMJvqpPEIZqxqNc1VWIfg34IT0N/SqfbmZiEhbAb1OPlF8ybKFtHaWsKY/ztVrjlg3Y8DMEU/OpwSCFcUWEJs75L+REKYxT5BplnLJ0SjYJiS2NaCeN+lJqBAmTElyeVAti+9c1w05nm1RS5Nsp6dMH2Ws2z6+tOLTPmeMnPGVhopVsNU5+zLweUnI7lNqDQMtGgpHDXtiR4TchdBdY1HQ9wJtUhTGOSce7zIlHbO8YPot6XTIDnfqYhyBaE2ypT5twtynfrp9REviCgvlsmweBGvjoR4aYNWcYWz8r0cr+gOcu0IeVUPQXXils93SgQXsz05gmPE9KdRn3sH76G2xpVd5J7sGoO5woDdovRbYEDxrLzjB30I4J5V4mn4e2DSeeT2o=
  template:
    metadata:
      creationTimestamp: null
      name: secret-files
      namespace: default
    type: Opaque


```

17-secret-values.yaml
```yaml
apiVersion: bitnami.com/v1alpha1
kind: SealedSecret
metadata:
  creationTimestamp: null
  name: secret-values
  namespace: default
spec:
  encryptedData:
    PASSWORD: AgCzxcDSx0aCrFG/0hePFRYdCbn5aS2DgQHWl+sxItG3fvKOrAn+QAyXOB8nOpEuUcciQwWIOz89jOT0079ERCPlUJZKd6g9GeNmUdnaWjejEERhUas32pMAIyKdO4+iuO15qd+RhXPVzyFbqkKASpt7CxZ9f2gMoHnE+pt/UbxaG7qxEkmZEJzYdg0sh4TFj2oE0I/FTIcfpy6XhERbmcxsbE5YB7MO3nlbDpxarRZFDaolmbhzpNzPqCgTjrU+4WjqkBjNttF0y9mUVMGdJcKmJMC4FPklTlHIXmKpH59qRPUmSimeORbthMzbbIf7uGbS1T4tamDL2sIrulvNYRcbSFZESVbEPy0TiiakwZw/vHebO0atL5kTCliyaqO3Gs0ewmy/m7L5XtscEgVG7nUniCpn7HdzIIWswc1gx+82qIRjytc50Tj3yVBIe9v4ucoI1FDaK1SJyoGI8PUNW2KdT4R2XemW5/71WV9vBL++btrTjv7w9cZ/zflsQ30BlOXMdNtknI3K6lR2cGZjnnQuaZP3qjRsMLvYhdzUYcU7mQ5RhqcG8PpgodtQ3cYXgdXmqOincErbYwbV3zSckmW7ytRb/CiHXwSfSw7pS2bbfgu510tDA+7/WLB4NOcaup6p3x5jjbQsoH/rR0JIOW6nZC59ZlgOeYDF0bbynpe53+cmBknF/CubjuCXh9Jg31Zv64esSnqBlMD+fg==
  template:
    metadata:
      creationTimestamp: null
      name: secret-values
      namespace: default
    type: Opaque
```

## labels and annotations

Labels and annotations are additional information that can be attatched to all resources from kubernetes. Labels are used by k8s in order to select and identify resources. Annotations are used to add information to the resources that k8s do not care about, but can be used by external libraries and applications as hints to perform something or special configurations.

Labels must use speicific [syntax](https://kubernetes.io/docs/concepts/overview/working-with-objects/labels/#syntax-and-character-set). Labels are composed by 2 parts, prefix and name. Prefix is used to identify the domain for this specific labels.

Annotations are only key pairs where both are strings.

18-annotations.yaml
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: annotaions
  annotations:
    mydomain.com/team: "team-pretty-cool"
    mydomain.com/vcs: "github.com/my-cool-app"
    some-application-domain/special-hint: "add-some-special-functionallity"
spec:
  selector:
    matchLabels:
      app: annotaions
  template:
    metadata:
      labels:
        app: annotaions
    spec:
      containers:
      - name: annotaions
        image: busybox:1.28
        command:
          - "sh"
          - "-c"
          - "while true; do echo \"hello\"; sleep 2; done;"
```