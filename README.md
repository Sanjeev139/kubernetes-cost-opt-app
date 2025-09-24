# Smart Kubernetes Cost Optimization Appliation

This is the application for autoscaling the kubernetes cluster based on the demand.

This is a Kubernetes-native service or add-on that dynamically monitors the usage of services and resources within a Kubernetes cluster or Virtual machine, automatically scaling them down, pausing, or even shutting them off when they are not in use. This can be achieved through intelligent monitoring, automated workflows, and integration with existing Kubernetes features like Horizontal Pod Autoscalers (HPA) and custom scaling logic

## Pre-requisite

1. Kubectl (https://kubernetes.io/docs/tasks/tools/install-kubectl-windows/)
2. Azure CLI (https://learn.microsoft.com/en-us/cli/azure/install-azure-cli-windows?tabs=azure-cli)
3. We need docker conatiner registry to upload the docker image. We are using Azure ECR to upload our docker images.
4. Docker Desktop (https://docs.docker.com/desktop/install/windows-install/)
5. Minikube (If you want to upload your docker images inside your local kubernetes cluster).
6. Prometheus metrics and Kubernetes APIs to identify idle or underused resources, such as services, pods, and nodes.

## Step to deploy your image to docker registry
- Login to the docker with the command docker login <registry_url> (registry-uri will be provided by azure admin). For example docker login myregistry.azurecr.io
- Tag the docker image with the command docker tag <image-name> <registry_url>/<repository_name>:<tag>. For example docker tag common-authn-tool myregistry.azurecr.io/hackathon-application
- Push the docker image to the Registry with the command docker push <registry_url>/<repository_name>. For example docker push myregistry.azurecr.io/hackathon-application

## Step to Deploy your service as a Docker Image to Kubernetes Cluster

- Prepare the `deployment.yaml` file for the deployement
```
apiVersion: apps/v1
kind: Deployment
metadata:
  name: hack-apps-deployment
spec:
  replicas: 2
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxSurge: 25%
      maxUnavailable: 25%
  selector:
    matchLabels:
      app: hack-application
  template:
    metadata:
      labels:
        app: hack-application
    spec:
      imagePullSecrets:
      - name: acr-secret
      containers:
      - name: hackathon-apps  # Ensure this name matches the container name
        image: sseosdu.azurecr.io/hackathon-apps:latest
        imagePullPolicy: Always
        resources:
          requests:
            cpu: "100m"   # Ensure you have a CPU request defined
            memory: "128Mi"  # Optional: You can also define memory requests
          limits:
            cpu: "500m"
            memory: "256Mi"  # Optional: You can also define memory limits
        ports:
        - containerPort: 9000
---
apiVersion: v1
kind: Service
metadata:
  name: hackathon-service
spec:
  type: LoadBalancer
  selector:
    app: hack-application
  ports:
    - protocol: TCP
      port: 80            # Expose port 80 externally
      targetPort: 9000    # Route traffic to port 9000 inside the pod
```

- After that, run the below command to apply the deployment to kubernetes cluster
`kubectl apply -f deployment.yaml`
- Now to check the deployment status, you can run the command `kubectl get deployments` . It'll give you the output like below
```
NAME                   READY   UP-TO-DATE   AVAILABLE   AGE
hack-apps-deployment   10/10   10           10          27h
```
- You can also check how many services are running inside that particular kubernetes cluster by running the command `kubectl get service`
```
NAME                TYPE           CLUSTER-IP     EXTERNAL-IP     PORT(S)        AGE
hackathon-service   LoadBalancer   10.0.191.180   13.71.127.222   80:32255/TCP   18h
```
- You can check, how many pods are runnung inside your kubernetes cluster by running the command `kubectl get pods`, It'll give you the below output.
```
NAME                                    READY   STATUS    RESTARTS   AGE
hack-apps-deployment-74d4bfbdc8-4x8pd   1/1     Running   0          54s
```

## Step to implement Horizontal Pod Autoscalar 
- You need to create yaml file like hpa.yaml
```
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: hack-apps-hpa
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: hack-apps-deployment
  minReplicas: 1
  maxReplicas: 10
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 1  # Reasonable utilization target
```
- Now, you need to apply this HPA to your service by ruuning the command `kubectl apply -f hpa.yaml`.
- You can see the status of HPA by running the command `kubectl get hpa`
```
NAME            REFERENCE                         TARGETS   MINPODS   MAXPODS   REPLICAS   AGE
hack-apps-hpa   Deployment/hack-apps-deployment   2%/1%     1         10        10         17h
```
- For Demo/Testing purpose you can just increase/decrease `averageUtilization` field inside your hpa.yaml file and then again need to apply it to kubernetes with `kubectl apply -f hpa.yaml`.

## Step to implement Prometheus Metrics
- install the promo-client inside your NodeJS applocation using `npm install prom-client`
- import the library `const promClient = require("prom-client")`
- Create the Default Metrics `promClient.collectDefaultMetrics();`
- Add below code
```
const promClient = require("prom-client");

promClient.collectDefaultMetrics();

const httpRequestCounter = new promClient.Counter({
    name: 'http_requests_total',
    help: 'The total number of HTTP requests',
    labelNames: ['method','endpoint']
})

// This will give you the request cound for the endpoint ' /get-role-based-data

httpRequestCounter.inc({method: 'GET', endpoint: '/get-role-based-data/'});

app.get('/metrics', async(req, res) => {
    res.set('Content-Type', promClient.register.contentType);
    res.send(await promClient.register.metrics());
})
```
- When you cann the /metrics API, Response be like
`http_requests_total{method="GET",endpoint="/"} 5`
