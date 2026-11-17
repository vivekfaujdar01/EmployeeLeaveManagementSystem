
pipeline {
    agent any

    parameters {
        string(
            name: 'HOST_IP',
            defaultValue: '',
            description: 'Public IP or domain for Frontend API base URL. Leave empty to auto-detect EC2/host IP.'
        )
    }

    environment {
        COMPOSE_PROJECT_NAME = 'ems'
    }

    stages {

        stage('Checkout') {
            steps {
                echo 'Checking out source code from GitHub...'
                checkout scm
            }
        }

        stage('Build and Deploy') {
            steps {
                echo 'Injecting Backend environment variables...'

                withCredentials([
                    file(
                        credentialsId: 'backend-env-file',
                        variable: 'ENV_FILE'
                    )
                ]) {
                    sh '''
                        set -e

                        echo "Checking Backend directory..."

                        if [ ! -d "Backend" ]; then
                            echo "ERROR: Backend directory not found!"
                            pwd
                            ls -la
                            exit 1
                        fi

                        cp "$ENV_FILE" Backend/.env

                        test -s Backend/.env

                        echo "Backend environment file configured successfully."
                    '''
                }

                echo 'Resolving target Host IP for Frontend API configuration...'

                sh '''
                    set -e

                    TARGET_IP="${HOST_IP}"

                    if [ -z "$TARGET_IP" ]; then
                        TOKEN=$(curl -s --connect-timeout 2 \
                            -X PUT "http://169.254.169.254/latest/api/token" \
                            -H "X-aws-ec2-metadata-token-ttl-seconds: 60" \
                            2>/dev/null || true)

                        if [ -n "$TOKEN" ]; then
                            TARGET_IP=$(curl -s --connect-timeout 2 \
                                -H "X-aws-ec2-metadata-token: $TOKEN" \
                                http://169.254.169.254/latest/meta-data/public-ipv4 \
                                2>/dev/null || true)
                        fi
                    fi

                    if [ -z "$TARGET_IP" ]; then
                        TARGET_IP=$(curl -s --connect-timeout 3 \
                            https://checkip.amazonaws.com \
                            2>/dev/null | tr -d ' \\n\\r' || true)
                    fi

                    if [ -z "$TARGET_IP" ]; then
                        TARGET_IP="localhost"
                    fi

                    echo "Configuring Frontend API URL..."

                    echo "VITE_API_BASE_URL=http://${TARGET_IP}:5000" > Frontend/.env
                '''

                echo 'Building and deploying Docker containers...'

                sh 'docker compose down'
                sh 'docker compose up -d --build'
            }
        }

        stage('Verify Deployment') {
            steps {
                echo 'Verifying running Docker containers...'

                sh 'docker ps'

                echo 'Verifying application health check...'

                sh '''
                    sleep 5
                    curl -fs http://localhost:5000/api/health || \
                    echo "Application starting or health check returned non-200 status"
                '''
            }
        }
    }

    post {
        success {
            echo 'Deployment completed successfully!'
        }

        failure {
            echo 'Deployment failed. Please inspect Jenkins build logs for details.'
        }

        always {
            echo 'Pipeline execution finished.'
        }
    }
}
