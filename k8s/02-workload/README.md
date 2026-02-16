# 02 Workloads
## Pods
Pods are the aggregation of common containers that perform some task, it can be a finity or infinity task. It is only used in general for tests and it is not recommended for production environment, it does not have a controller for its lifecyle, it is not recoverable if it is deleted. It can affect node capability to restart.

### 01-simple-pod.yaml
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: simple-pod
spec:
  containers:
    - name: hostpath-volume-container
      image: debian:trixie-slim
      command:
        - "/bin/sh"
        - "-c"
        - "while true; do echo Hello from the host path volume; sleep 10; done;"
```

## Node Selector

Whenever a pod is created it is scheduled to run in one node (VM). It might be one needs a pod to run in a specific nodepool with special machines dedicated to some specific application class, like machines with GPU, machines that are memory optimized, or a nodepool that is dedicated to a specific kind of application due to quality of service. Usiong nodeName it is possible to make the scheduler send the pod to run in a specific node.

### 02-simple-pod-node-name.yaml
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: simple-pod-node-select
spec:
  nodeName: multi-node-demo-m02
  containers:
    - name: hostpath-volume-container
      image: debian:trixie-slim
      command:
        - "/bin/sh"
        - "-c"
        - "while true; do echo Hello from the host path volume; sleep 10; done;"
```

## Init conatiners
It is possible to use init containers to run before the main image/sidecar is started. It can be used to performan commands and actions in preparation for the main container. The limitation for this is that initcontainer must be the same image as one of the conatiners be ran in the pod.

### 03-pod-init-container.yaml
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: init-container
spec:
  volumes:
    - name: folder
      emptyDir: {}
  initContainers:
    - name: create file
      image: debian:trixie-slim # must be the same as the one in the conatiners
      volumeMounts:
        - mountPath: /tmp
          name: folder
      command:
        - "/bin/sh"
        - "-c"
        - "echo  \"my file\" > /tmp/file.txt"
  containers:
    - name: hostpath-volume-container
      image: debian:trixie-slim
      command:
        - "/bin/sh"
        - "-c"
        - "while true; do echo Hello from the host path volume; cat /tmp/file.txt; sleep 10; done;"
      volumeMounts:
        - name: folder
          mountPath: /tmp
          readOnly: true
```

### Probes and Ports
#### Probes
Probes are used to assert workload's liveness for the scheduler to restart it in case it is not "live" and to guarantee that the workload is ready to receive traffic. The startup probe is used whenever you have a slow start application, this probe is executed before liveness and readiness probe are executed.

* Readiness probe: Test if the application can receive traffic, in case of failure the pod will not receive traffic;
* Liveness probe: Test if the application is running correctly, in case of failure the pod will be restarted by the scheduler. This should have a higher threshould than rediness probe.
* Startup probe: to delay the execution of readiness and liveness probe whenever you have a slow start application.

#### Ports
It represents what ports the pod is exposing. The ports can be named and the naming can be used in the workload manifest as well as other manifests like service.

04-probs-port-nginx.yaml
```yaml
apiVersion: v1
data:
  nginx-custom.conf: |-
    server {
        listen 9090;
        server_name localhost;

        location /healthcheck {
            access_log   off;
            return 200 "nginx OK\n";
        }
    }

    server {
        listen 8080;
        server_name localhost;

        location /my-path {
            access_log   on;
            return 200 "content OK\n";
        }
    }
kind: ConfigMap
metadata:
  name: nginx-config
---
apiVersion: v1
kind: Service
metadata:
  labels:
    app: nginx-pod
  name: nginx-pod
spec:
  ports:
    - name: app
      port: 80
      protocol: TCP
      targetPort: app
  selector:
    app: nginx-pod
  type: ClusterIP
---
apiVersion: v1
kind: Pod
metadata:
  name: probes-ports-nginx
  labels:
    app: nginx-pod
spec:
  volumes:
    - name: folder
      configMap:
        name: nginx-config
        items:
          - key: nginx-custom.conf
            path: nginx-custom.conf
  containers:
    - name: webapp
      image: nginx:latest
      volumeMounts:
        - mountPath: /etc/nginx/conf.d/nginx-custom.conf
          name: folder
          subPath: nginx-custom.conf
      livenessProbe: # Restarts the container if it fails
        httpGet:
          port: health
          path: /healthcheck
        initialDelaySeconds: 5
        periodSeconds: 5
        successThreshold: 1
        failureThreshold: 2
      readinessProbe: # tell if the container is ready to receive traffic
        exec:
          command:
            - "service"
            - "nginx"
            - "status"
        failureThreshold: 3
        periodSeconds: 1
      ports: # exposed ports (the names are good for binding)
        - name: health
          containerPort: 9090
        - name: app
          containerPort: 8080
```

## Volumes

We can use volumes for:
* Add to the container environment variables through configmaps or secrets;
* Change readability of some folders;
* Add some files from configmaps or secrets;
* Add permanent storage capabilities using any CSI complient solution, like disks on a cloud platform, storages, etc...;
* Map some folder from the container to the host node;

05-volumes.dockerfile
```dockerfile
FROM debian:trixie-slim

RUN mkdir -p /mnt/files &&  \
    echo "file 1" > /mnt/files/file1.txt && \
    echo "file 2" > /mnt/files/file2.txt
```
In the follow example we have 3 volumes:
* folder: it is an empty folder;
* host-var: it maps the host folder /var
* file3: it maps a file inside a configmap. In this option if the items are not specified and the subpath is not used the file will be added, but the other files from the folder will be deleted;

05-volumes.yaml
```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: file3
data:
  file3.txt: |-
    file 3
---
apiVersion: v1
kind: Pod
metadata:
  name: volumes-pod
spec:
  volumes: #the 
    - name: folder
      emptyDir: {}
    - name: host-var
      hostPath:
        path: /var
    - name: file3
      configMap:
        name: file3
        # items:
        #   - key: file3.txt
        #     path: file3.txt
  containers:
    - name: hostpath-volume-container
      image: debian:trixie-slim
      command:
        - "/bin/sh"
        - "-c"
        - "while true; do echo Hello from the host path volume;  sleep 10; done;"
      resources:
        limits:
          memory: 50Mi
          cpu: 1000m # used only on special cases
        requests:
          cpu: 200m
          memory: 50Mi
      volumeMounts:
        - name: folder
          mountPath: /randomfolder
        - name: host-var
          mountPath: /mnt/host/var
        - name: file3
          mountPath: /mnt/files
          #subPath: file3.txt
```
In the follow example is shown 2 ways to include environment variables to the container:
* Directly in the manifest declaration;
* Using literals on a configmap.
  
06-envs.yaml
```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: envs
data:
  entrypoint.sh: |-
    while true
    do 
      echo "This is CM_ENV_VAR: ${CM_ENV_VAR}"
      echo "This is ENV_VAR: ${ENV_VAR}"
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
apiVersion: v1
kind: Pod
metadata:
  name: envs
  labels:
    app.kubernetes.io/instance: envs
spec:
  volumes:
    - name: script
      configMap:
        name: envs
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
      env:
        - name: ENV_VAR
          value: bar
      envFrom:
        - configMapRef:
            name: env-var
      resources:
        limits:
          memory: 128Mi
        requests:
          cpu: 100m
          memory: 128Mi
```

## Deployment

Pods by itself do not define semantics and life cycle there are other workloads that have defined semantics and life cycles. It rollout replicasets that will rollout pods. Deployment have revisions so it is possible to rollback to previous version. It enables to have replicas as well, to be able to scale the workload horizontally.
Deployments represent a persistent application that is stateless.

07-deployment.yaml
```yaml
apiVersion: v1
data:
  nginx-custom.conf: |-
    server {
        listen 9090;
        server_name localhost;

        location /healthcheck {
            access_log   off;
            return 200 "nginx OK\n";
        }
    }

    server {
        listen 8080;
        server_name localhost;

        location /my-path {
            access_log   on;
            return 200 "content OK\n";
        }
    }
kind: ConfigMap
metadata:
  name: update-strategy
---
apiVersion: v1
kind: Service
metadata:
  labels:
    app: update-strategy
  name: update-strategy
spec:
  ports:
    - name: app
      port: 80
      protocol: TCP
      targetPort: app
  selector:
    app: update-strategy
  type: ClusterIP
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: update-strategy
  labels:
    app.kubernetes.io/instance: update-strategy
spec:
  replicas: 1
  selector:
    matchLabels:
      app.kubernetes.io/name: app
  template:
    metadata:
      labels:
        app.kubernetes.io/name: app
        app: update-strategy
    spec:
      securityContext:
        fsGroup: 41808
        runAsUser: 101
        runAsGroup: 101
        runAsNonRoot: true
      volumes:
        - name: folder
          configMap:
            name: update-strategy
            items:
              - key: nginx-custom.conf
                path: nginx-custom.conf
        - name: temp
          emptyDir: {}
        - name: run
          emptyDir: {}
      containers:
        - name: webapp
          image: nginxinc/nginx-unprivileged:alpine3.19 #alpine3.17
          volumeMounts:
            - mountPath: /etc/nginx/conf.d/nginx-custom.conf
              name: folder
              subPath: nginx-custom.conf
            - mountPath: /var/cache/nginx/
              name: temp
            - mountPath: /var/run
              name: run
          livenessProbe: # Restarts the container if it fails
            httpGet:
              port: health
              path: /healthcheck
            periodSeconds: 5
            successThreshold: 1
            failureThreshold: 2
          readinessProbe:
            httpGet:
              port: health
              path: /healthcheck
            initialDelaySeconds: 70
            periodSeconds: 5
            successThreshold: 1
            failureThreshold: 2
          ports: # exposed ports (the names are good for binding)
            - name: health
              containerPort: 9090
            - name: app
              containerPort: 8080
          resources:
            limits:
              memory: 128Mi
            requests:
              cpu: 100m
              memory: 128Mi
```

## Statefulset

Those workloads, as the name suggests, are used for stateful workloads, it is possible to have unique identification for each pod. The most common use case is with distributed data.

08-statefulset.yaml
```yaml
apiVersion: v1
data:
  nginx-custom.conf.template: |-
    server {
        listen 8080;
        server_name localhost;

        location /host {
            access_log   on;
            return 200 "host ${HOSTNAME}\n";
        }
    }
kind: ConfigMap
metadata:
  name: nginx-config
---
apiVersion: v1
kind: Service
metadata:
  name: stateful-app-headless
spec:
  type: ClusterIP
  selector:
    app: stateful-app
  clusterIP: None
---
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: stateful-app
spec:
  selector:
    matchLabels:
      app: stateful-app
  serviceName: stateful-app-headless
  replicas: 2
  template:
    metadata:
      labels:
        app: stateful-app
    spec:
      volumes:
        - name: config
          configMap:
            name: nginx-config
            items:
              - key: nginx-custom.conf.template
                path: nginx-custom.conf.template
      containers:
      - name: web-app
        image: nginx:latest
        ports:
        - containerPort: 8080
          name: web
        volumeMounts:
          - name: config
            mountPath: /etc/nginx/templates/nginx-custom.conf.template
            subPath: nginx-custom.conf.template
```

## Jobs

This workload is used in order to execute workloads that run for sometime to execute punctual actions. It is possible also to create scheduled jobs using CronJobs kind as well.
It is possible to create  a lot of complex configurations in order to assert if the job was successful.

09-jobs.yaml
```yaml
apiVersion: batch/v1
kind: Job
metadata:
  name: pi
spec:
  parallelism: 3
  completions: 10
  ttlSecondsAfterFinished: 100
  template:
    spec:
      containers:
      - name: pi
        image: perl
        command: ["perl",  "-Mbignum=bpi", "-wle", "print bpi(2000)"]
      restartPolicy: Never
```

10-cronJobs.yaml
```yaml
apiVersion: batch/v1
kind: CronJob
metadata:
  name: myjob
spec:
  schedule: "* * * * *"
  concurrencyPolicy: Replace
  successfulJobsHistoryLimit: 2
  timeZone: "Etc/UTC"
  jobTemplate:
    spec:
      template:
        spec:
          containers:
          - name: hello
            image: busybox:1.28
            command:
            - /bin/sh
            - -c
            - date; echo Hello from the Kubernetes cluster
          restartPolicy: OnFailure
```

## Scheduling
When using the controlled workloads like deployments, statefulsets and jobs it is possible to try to controll where the resulting pods will be scheduled, depending on some domain restriction (zones, resource usage, application QoS, etc...). There are at least 3 way to do this scheduling hints:

### NodeSelector
Using labels to select a node class/domain;

11-scheduling-selector.yaml
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: app-2
spec:
  selector:
    matchLabels:
      app: app-2
  template:
    metadata:
      labels:
        app: app-2
    spec:
      nodeSelector:
        kubernetes.io/hostname: "minikube-multinode"
      containers:
      - name: app
        image: busybox:1.28
        resources:
          limits:
            memory: "128Mi"
            cpu: "500m"
        command:
          - "sh"
          - "-c"
          - "while true; do echo \"hello\"; sleep 2; done;"
```
### Node Affinity
Using boolean expressions with labels and label-values to dictate prefered or mandatory which class/domain of node the worklolads should be scheduled;

12-scheduling-affinity.yaml
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: special-app
spec:
  selector:
    matchLabels:
      app: special-app
  template:
    metadata:
      labels:
        app: special-app
    spec:
      # nodeSelector:
      #   app-type: "special"
      affinity:
        nodeAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:
            nodeSelectorTerms:
              - matchExpressions:
                - key: "app-type"
                  operator: "In"
                  values: 
                  - "special"
                - key: "cpu"
                  operator: "NotIn"
                  values:
                  - "high"
      tolerations: 
        - key: "app"
          operator: "Equal"
          value: "special"
          effect: "NoSchedule"
      containers:
      - name: box
        image: busybox:1.28
        resources:
          limits:
            memory: "128Mi"
            cpu: "500m"
        command:
          - "sh"
          - "-c"
          - "while true; do echo \"hello\"; sleep 2; done;"
```
### Pod Anti-Affinity
Using boolean expressions with labels and label-values to dictate conditions for pod scheduling based on other pods that are in the same node.

13-scheduling-anti-affinity.yaml
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: special-app-affinity
spec:
  replicas: 2
  selector:
    matchLabels:
      app: special-app-affinity
  template:
    metadata:
      labels:
        app: special-app-affinity
    spec:
      nodeSelector:
         app-type: "special"
      affinity:
        podAntiAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:
            - labelSelector:
                matchExpressions:
                  - key: app
                    operator: In
                    values:
                    - special-app-affinity
              topologyKey: kubernetes.io/hostname
      tolerations: 
        - key: "app"
          operator: "Equal"
          value: "special"
          effect: "NoSchedule"
      containers:
      - name: box
        image: busybox:1.28
        resources:
          limits:
            memory: "128Mi"
            cpu: "500m"
        command:
          - "sh"
          - "-c"
          - "while true; do echo \"hello\"; sleep 2; done;"
```
## Spread

Spread is a little bit different from affinity/anti-affinity although it is used for scheduling is not directly to dictated where it should be scheduled, but it is to dictate how the pods should be spread accross one or more domains.
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: special-app-spread
spec:
  replicas: 7
  selector:
    matchLabels:
      app: special-app-spread
  template:
    metadata:
      labels:
        app: special-app-spread
    spec:
      topologySpreadConstraints:
        - maxSkew: 5
          topologyKey: kubernetes.io/hostname
          whenUnsatisfiable: DoNotSchedule
          labelSelector:
            matchLabels:
              app: special-app-spread
      nodeSelector:
         app-type: "special"
      tolerations: 
        - key: "app"
          operator: "Equal"
          value: "special"
          effect: "NoSchedule"
      containers:
      - name: box
        image: busybox:1.28
        resources:
          limits:
            memory: "128Mi"
            cpu: "500m"
        command:
          - "sh"
          - "-c"
          - "while true; do echo \"hello\"; sleep 2; done;"
```

## Security
It is possible to dictate security directives for conatiner or pod level in order to make it more secure. It is possible to dictate if the container can or not run as root user, if this user has scalation permission, and if the filesystem is readonly or not. It is possible also to restrict capabilities directly on cgroup level as well, to control what the pod/container can or can't do.

15-security.yaml
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: security
  labels:
    app.kubernetes.io/instance: security
spec:
  replicas: 1
  selector:
    matchLabels:
      app.kubernetes.io/name: security
  template:
    metadata:
      labels:
        app.kubernetes.io/name: security
        app: security
    spec:
      securityContext:
        fsGroup: 41808 #complementary group that is bound to the user
        runAsUser: 101 #user and group that the main process will be bound
        runAsGroup: 101
        runAsNonRoot: true #if the conatiner can or can't be run as root.
      volumes:
        - name: temp
          emptyDir: {}
      containers:
        - name: generate-logs
          image: busybox:1.28
          command:
            - "/bin/sh"
            - "-c"
            - "while true; do echo \"Hello from the host path volume\" > /tmp/my-file.txt; cat /tmp/my-file.txt; rm /tmp/my-file.txt; sleep 10; done;"
          volumeMounts:
            - mountPath: /tmp # using emptyDir is possible to make folder writtable whenever pod has readOnlyRootFilesystem
              name: temp
          ports: # exposed ports (the names are good for binding)
            - name: health
              containerPort: 9090
            - name: app
              containerPort: 8080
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
            capabilities: #cgroup capabilities
              drop:
                - ALL
```