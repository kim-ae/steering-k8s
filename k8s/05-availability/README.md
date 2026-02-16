# 05 Availability

There are some strategies to make the workloads in the cluster high available, we can divide it in:
* Guarantee availability in case of updates and changes in the workloads, this can be achieved with Pod Disruption Budget and Update Strategy.
* Guarantee availability in case of increased traffic to the workloads, this can be achieved with horizontal pod autoscaler.

## Pod Disruption Budget (PDB)
The PDB can be used to guarantee a minAvailability or maxUnavailability during cluster/nodes maintanance.

23-deployment-update-strategy.yaml
```yaml
apiVersion: policy/v1
kind: PodDisruptionBudget
metadata:
  name: update-strategy
spec:
  minAvailable: 30%
  selector:
    matchLabels:
      app: update-strategy
```
 
## Horizontal Pod Autoscaler (HPA)
The HPA can use the metrics server to use metrics in order to decide if it needs to scale up or down the pods for a specific workload.
This specific example will scale up until it has 3 replicas if the avarage cpu utilization reaches 90%.

23-deployment-update-strategy.yaml
```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: update-strategy
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: update-strategy
  minReplicas: 2
  maxReplicas: 3
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 90
```

## Update Strategy

This spec is used by the deployment to decide how it will rollout a new version for the replicaset.

23-deployment-update-strategy.yaml
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: update-strategy
  labels:
    app.kubernetes.io/instance: update-strategy
spec:
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxSurge: 2
      maxUnavailable: 0
  selector:
    matchLabels:
      app.kubernetes.io/name: app
  template:
    metadata:
      labels:
        app.kubernetes.io/name: app
        app: update-strategy
    spec:
      affinity:
        nodeAffinity:
          preferredDuringSchedulingIgnoredDuringExecution:
            - preference:
                matchExpressions:
                  - key: "app-type"
                    operator: "In"
                    values: 
                    - "special"
              weight: 100
      tolerations: 
        - key: "app"
          operator: "Equal"
          value: "special"
          effect: "NoSchedule"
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
          image: nginxinc/nginx-unprivileged:alpine3.17 #alpine3.17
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
            initialDelaySeconds: 30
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
              cpu: 50m
              memory: 128Mi

```