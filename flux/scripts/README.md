## Pre requisits
* minikube;
* flux;
* kubectl;
* curl;
* openssl;
* git

## Steps
1. Execute bootstrap to create the repositories, start minikube and bootstrap flux.
2. Execute configure-main to configure infrastructure workloads;
3. Build and Push java-example-application to a registry;
4. Execute create-ssh-key to create the ssh key that will be used for image update on namespace awesome-system;
5. Execute configure namespaces to bootstrap namespace structure for awesome-system;
6. Configure awesome-system.flux-config to deploy the desired applications
7. Use `sudo echo "10.98.230.71 example.kimae.com sigma-example.kimae.com alpha-example.kimae.com" >> /etc/hosts` to configure ingress access
   * Change domain accordingly with what you would like to call it