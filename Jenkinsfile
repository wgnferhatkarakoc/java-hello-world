pipeline {
    agent any

    environment {
        GIT_REPO_URL   = "https://github.com/wgnferhatkarakoc/java-hello-world.git"
        GIT_BRANCH     = "main"
        NEXUS_REGISTRY = "192.168.76.128:8082"
        IMAGE_NAME     = "java-hello-world"
        NEXUS_CREDS_ID = "nexus-creds"
        SONAR_HOST_URL = "http://192.168.76.128:9000"
        SONAR_TOKEN_ID = "sonar-token"
        SONAR_PROJECT  = "java-hello-world"
        TRIVY_SEVERITY = "HIGH,CRITICAL"
        MAVEN_IMAGE    = "maven:3.9-eclipse-temurin-17"
        HOST_WS_DIR    = "/var/lib/docker/volumes/ci-cd_jenkins_home/_data/workspace/ferhat-deneme"
        HOST_M2_DIR    = "/var/lib/docker/volumes/ci-cd_jenkins_home/_data/.m2"
        HOST_TRIVY_DIR = "/var/lib/docker/volumes/ci-cd_jenkins_home/_data/.trivy-cache"
    }

    stages {
        stage('Checkout') {
            steps {
                git branch: "${GIT_BRANCH}", url: "${GIT_REPO_URL}"
            }
        }

        stage('Generate Short Image Tag') {
            steps {
                script {
                    def shortHash = sh(
                        script: """
                            COMMIT_SHORT=\$(git rev-parse --short=6 HEAD 2>/dev/null || echo "nogit")
                            SEED="${JOB_NAME}-${BUILD_NUMBER}-\${COMMIT_SHORT}-\$(date +%s%N)"
                            printf "%s" "\$SEED" | sha256sum | cut -c1-8
                        """,
                        returnStdout: true
                    ).trim()

                    env.IMAGE_TAG = shortHash
                    env.FULL_IMAGE = "${NEXUS_REGISTRY}/${IMAGE_NAME}:${env.IMAGE_TAG}"
                    echo "Kisa imaj tag'i: ${env.IMAGE_TAG}"
                    echo "Push edilecek imaj: ${env.FULL_IMAGE}"
                }
            }
        }

        stage('SonarQube Analysis') {
            steps {
                withCredentials([string(credentialsId: "${SONAR_TOKEN_ID}", variable: 'SONAR_TOKEN')]) {
                    sh """
                        mkdir -p "${HOST_M2_DIR}"
                        docker run --rm \
                          -v "${HOST_WS_DIR}:/usr/src" \
                          -v "${HOST_M2_DIR}:/root/.m2" \
                          -w /usr/src \
                          ${MAVEN_IMAGE} \
                          mvn clean verify org.sonarsource.scanner.maven:sonar-maven-plugin:sonar \
                            -Dsonar.projectKey=${SONAR_PROJECT} \
                            -Dsonar.projectName=${SONAR_PROJECT} \
                            -Dsonar.host.url=${SONAR_HOST_URL} \
                            -Dsonar.login=\${SONAR_TOKEN}
                    """
                }
            }
        }

        stage('Docker Build (No Cache)') {
            steps {
                sh """
                    docker build --no-cache -t "${FULL_IMAGE}" .
                """
            }
        }

        stage('Trivy Security Scan') {
            steps {
                sh """
                    mkdir -p "${HOST_TRIVY_DIR}"
                    docker run --rm \
                      -v /var/run/docker.sock:/var/run/docker.sock \
                      -v "${HOST_TRIVY_DIR}:/root/.cache" \
                      aquasec/trivy:latest image \
                      --timeout 15m \
                      --severity ${TRIVY_SEVERITY} \
                      --exit-code 1 \
                      ${FULL_IMAGE}
                """
            }
        }

        stage('Push to Nexus') {
            steps {
                withCredentials([usernamePassword(credentialsId: "${NEXUS_CREDS_ID}", usernameVariable: 'NEXUS_USER', passwordVariable: 'NEXUS_PASS')]) {
                    sh """
                        printf "%s" "\$NEXUS_PASS" | docker login "${NEXUS_REGISTRY}" -u "\$NEXUS_USER" --password-stdin
                        docker push "${FULL_IMAGE}"
                    """
                }
            }
        }
    }

    post {
        always {
            sh """
                if [ -n "${FULL_IMAGE}" ]; then
                    docker rmi "${FULL_IMAGE}" || true
                fi
            """
        }
    }
}
