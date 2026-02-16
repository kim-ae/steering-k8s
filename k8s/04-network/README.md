# 04 Network

Kubernetes uses virtual networks to be able to comunicate between the workloads. There are 2 concepts that complement each other to expose workloads throubh the virtual network created inside the clsuter.

## Service

Service is the default way to expose the workloads between nodes, to be reached through ip or DNS. 

### ClusterIP

This service type will create a DNS entry and enable load balace the traffic from inside the cluster to the desired workloads. In this case you can use another port to receive the traffic and send to the correct containerPort.

18-service-clusterip.yaml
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
  name: service-clusterip
---
apiVersion: v1
kind: Service
metadata:
  name: service-clusterip
spec:
  type: ClusterIP
  selector:
    app: service-clusterip
  ports:
    - name: web
      port: 80
      targetPort: web
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: service-clusterip
spec:
  selector:
    matchLabels:
      app: service-clusterip
  replicas: 2
  template:
    metadata:
      labels:
        app: service-clusterip
    spec:
      volumes:
        - name: config
          configMap:
            name: service-clusterip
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

### Headless
This is a special ClusterIP type for the services used to create a specific DNS for statefulset pods.
The pod dns will be in the format: <pod-name>.<service-name>.<namespace>.svc.cluster.local.

19-service-headless.yaml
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
  name: service-headless
---
apiVersion: v1
kind: Service
metadata:
  name: service-headless
spec:
  type: ClusterIP
  selector:
    app: service-headless
  clusterIP: None
---
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: service-headless
spec:
  selector:
    matchLabels:
      app: service-headless
  serviceName: service-headless
  replicas: 2
  template:
    metadata:
      labels:
        app: service-headless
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

### LoadBalancer
Load Balancer type is a special type that needs specific implementations to be able to work. It is used in general to expose the k8s externally through specific load balancer. This type is used for platformas that have this implementation in place.

20-service-lb.yaml
```yaml
apiVersion: v1
kind: Service
metadata:
  name: service-lb
spec:
  selector:
    app: service-lb
  ports:
  - port: 80
    targetPort: web
  type: LoadBalancer
---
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
  name: service-lb
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: service-lb
spec:
  selector:
    matchLabels:
      app: service-lb
  replicas: 1
  template:
    metadata:
      labels:
        app: service-lb
    spec:
      volumes:
        - name: config
          configMap:
            name: service-lb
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

### NodePort

This is another way to expose a service externally without the need to have the load balancer implementation in place. The service is exposed through one specific node, using the IP of this specific node and a port allocated on this node.

21-service-nodeport.yaml
```yaml
apiVersion: v1
kind: Service
metadata:
  name: service-nodeport
spec:
  selector:
    app: service-nodeport
  ports:
  - port: 80
    targetPort: web
  type: NodePort
---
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
  name: service-nodeport
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: service-nodeport
spec:
  selector:
    matchLabels:
      app: service-nodeport
  replicas: 1
  template:
    metadata:
      labels:
        app: service-nodeport
    spec:
      volumes:
        - name: config
          configMap:
            name: service-nodeport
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

## Ingress

The ingress is a object built on top of service layer, it gives more capabilitiers like, SSL termination and name-based virtual hosting. It depends on a ingress controller (most common one being the nginx implementation for k8s ingress). The ingress controller works more or less like a reverse proxy by routing the requests to internal services based on host and path rules.

In this example we will install ingress using minikube addon:
```shell
minikube addons enable ingress -p minikube-multinode 
minikube service ingress-nginx-controller --url -p minikube-multinode 
```

**IMPORTANT**: Currently ingress feature is frozen. All new features are being implemented focused on Gateway API instead.

22-network-ingress.yaml
```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: network-ingress
spec:
  rules:
    - host: example.ingress.com
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: network-ingress
                port:
                  name: http
---
apiVersion: v1
kind: Service
metadata:
  name: network-ingress
spec:
  selector:
    app: network-ingress
  ports:
  - name: http
    port: 80
    targetPort: 8080
---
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
  name: network-ingress
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: network-ingress
spec:
  selector:
    matchLabels:
      app: network-ingress
  replicas: 1
  template:
    metadata:
      labels:
        app: network-ingress
    spec:
      volumes:
        - name: config
          configMap:
            name: network-ingress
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

## NetworkPolicy

It is possible restrict even more the access to and from the workload. This is achieved using NetworkPolicy. The restrictions can be done using labels if the allowed resources are form inside the cluster or using ips if it is from outside.

23-network-policy.yaml
```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: test-network-policy
spec:
  podSelector:
    matchLabels:
      app: restricted-application
  policyTypes:
  - Ingress
  - Egress
  ingress:
  - from:
    - podSelector:
        matchLabels:
          app: can-access
    ports:
    - protocol: TCP
      port: 8080
  egress:
  - to:
    - podSelector:
        matchLabels:
          k8s-app: kube-dns
      namespaceSelector:
        matchLabels:
          kubernetes.io/metadata.name: kube-system
    - podSelector:
        matchLabels:
          app: can-access
---
apiVersion: v1
kind: Service
metadata:
  name: restricted-application
spec:
  selector:
    app: restricted-application
  ports:
  - port: 8080
    targetPort: 8080
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: restricted-application
  labels:
    app: restricted-application
spec:
  selector:
    matchLabels:
      app: restricted-application
  replicas: 1
  template:
    metadata:
      labels:
        app: restricted-application
    spec:
      volumes:
        - name: config
          configMap:
            name: network-policy
            items:
              - key: nginx-custom.conf.template
                path: nginx-custom.conf.template
      containers:
        - name: restricted-application
          image: nginx
          imagePullPolicy: IfNotPresent
          ports:
          - name: http
            containerPort: 8080
          resources:
            requests:
              cpu: 100m
              memory: 128M
            limits:
              memory: 128M
          volumeMounts:
          - name: config
            mountPath: /etc/nginx/templates/nginx-custom.conf.template
            subPath: nginx-custom.conf.template
---
apiVersion: v1
kind: Service
metadata:
  name: can-access
spec:
  selector:
    app: can-access
  ports:
  - port: 8080
    targetPort: 8080
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: can-access
spec:
  selector:
    matchLabels:
      app: can-access
  replicas: 1
  template:
    metadata:
      labels:
        app: can-access
    spec:
      volumes:
        - name: config
          configMap:
            name: network-policy
            items:
              - key: nginx-custom.conf.template
                path: nginx-custom.conf.template
      containers:
        - name: can-access
          image: nginx
          imagePullPolicy: IfNotPresent
          ports:
          - name: http
            containerPort: 8080
          resources:
            requests:
              cpu: 100m
              memory: 128M
            limits:
              memory: 128M
          volumeMounts:
          - name: config
            mountPath: /etc/nginx/templates/nginx-custom.conf.template
            subPath: nginx-custom.conf.template
---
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
  name: network-policy
```