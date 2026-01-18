
# copy to the remote server
scp Dockerfile root@<SERVER_IP>:/root/jenkins-ci-tools/


# build docker image and run using local image
docker build -t jenkins-ci-tools:1.0 .

# list jenkins image
docker images | grep jenkins-ci-tools

# stop exist contaienrs and remove it
docker stop jenkins
docker rm jenkins

# run the new new container using new tag
docker run -d \
  --name jenkins \
  -p 8080:8080 \
  -p 50000:50000 \
  -v jenkins_home:/var/jenkins_home \
  -v /var/run/docker.sock:/var/run/docker.sock \
  jenkins-ci-tools:1.0



# check logs
docker logs -f jenkins


# Check tools inside Jenkins container
docker exec -it jenkins bash
docker --version
kubectl version --client
aws --version
git lfs version
terraform -v


# build locally on the host with repo tag
docker build -t <dockerhub-username>/jenkins-ci-tools:1.0 .


# login to docker hub
docker login

# push
docker push <dockerhub-username>/jenkins-ci-tools:1.0





# using github
git init
git add Dockerfile
git commit -m "Add Jenkins CI tools Dockerfile"
git remote add origin git@github.com:<github-username>/jenkins-ci-tools.git
git push -u origin main


git clone git@github.com:<github-username>/jenkins-ci-tools.git
cd jenkins-ci-tools