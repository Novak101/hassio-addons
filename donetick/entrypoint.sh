#!/usr/bin/with-contenv bashio


# Storage settings
export DT_STORAGE_STORAGE_TYPE=$(bashio::config 'storage_type')
export DT_STORAGE_MAX_FILE_SIZE=$(bashio::config 'storage_max_file_size')
export DT_STORAGE_MAX_USER_STORAGE=$(bashio::config 'storage_max_user_storage')
# Local storage defaults to a path relative to the binary's working
# directory, which lives inside the container image, not the /data volume.
# Every add-on update recreates the container from a fresh image, silently
# wiping anything stored there (this is why profile photos and attachments
# were disappearing on update). /data is the only path Supervisor persists
# across updates.
export DT_STORAGE_BASE_PATH="/data/uploads"

# Envirment variables:
export DT_TELEGRAM_TOKEN=$(bashio::config 'telegram_token')
export DT_PUSHOVER_TOKEN=$(bashio::config 'pushover_token')
export DT_DISABLE_SIGNUP=$(bashio::config 'disable_signup')

# OAuth2 settings
export DT_OAUTH2_CLIENT_ID=$(bashio::config 'oauth2_client_id')
export DT_OAUTH2_CLIENT_SECRET=$(bashio::config 'oauth2_client_secret')
export DT_OAUTH2_REDIRECT_URL=$(bashio::config 'oauth2_redirect_url')
export DT_OAUTH2_AUTH_URL=$(bashio::config 'oauth2_auth_url')
export DT_OAUTH2_TOKEN_URL=$(bashio::config 'oauth2_token_url')
export DT_OAUTH2_USER_INFO_URL=$(bashio::config 'oauth2_user_info_url')
export DT_OAUTH2_NAME=$(bashio::config 'oauth2_name')

#JWT settings
export DT_JWT_SECRET=$(bashio::config 'jwt_secret')
export DT_JWT_SESSION_TIME=$(bashio::config 'jwt_session_time')
export DT_JWT_MAX_REFRESH=$(bashio::config 'jwt_max_refresh')

# Email settings
export DT_EMAIL_HOST=$(bashio::config 'email_host')
export DT_EMAIL_PORT=$(bashio::config 'email_port')
export DT_EMAIL_KEY=$(bashio::config 'email_key')
export DT_EMAIL_EMAIL=$(bashio::config 'email_email')
export DT_EMAIL_APP_HOST=$(bashio::config 'email_appHost')


#Server settings 

export DT_SERVER_READ_TIMEOUT=$(bashio::config 'server_read_timeout')
export DT_SERVER_WRITE_TIMEOUT=$(bashio::config 'server_write_timeout')
export DT_SERVER_RATE_PERIOD=$(bashio::config 'server_rate_period')
export DT_SERVER_RATE_LIMIT=$(bashio::config 'server_rate_limit')

# Scheduler settings
export DT_SCHEDULER_JOBS_DUE_JOB=$(bashio::config 'scheduler_jobs_due_job')
export DT_SCHEDULER_JOBS_OVERDUE_JOB=$(bashio::config 'scheduler_jobs_overdue_job')
export DT_SCHEDULER_JOBS_PRE_DUE_JOB=$(bashio::config 'scheduler_jobs_pre_due_job')

# HTTPS via Tailscale cert. Runs on every start -- `tailscale cert` is a safe
# no-op if the existing cert is still valid, and renews it if it's close to
# expiry, so this doubles as the renewal mechanism. Requires host_network: true
# so this container can reach the HOST's own tailscaled over its local API --
# `tailscale cert` must run from the machine that owns the hostname's identity,
# it can't be issued by a peer. Falls back to plain HTTP on any failure rather
# than blocking startup -- a broken cert fetch should not take the whole add-on
# down (see the Tailscale Services incident this replaced).
if bashio::config.true 'enable_https'; then
    DT_TAILSCALE_HOSTNAME=$(bashio::config 'tailscale_hostname')
    bashio::log.info "Fetching/renewing Tailscale cert for ${DT_TAILSCALE_HOSTNAME}..."
    if tailscale cert --cert-file /data/donetick.crt --key-file /data/donetick.key "${DT_TAILSCALE_HOSTNAME}"; then
        export DT_SERVER_CERT_FILE=/data/donetick.crt
        export DT_SERVER_KEY_FILE=/data/donetick.key
        bashio::log.info "HTTPS enabled, serving as https://${DT_TAILSCALE_HOSTNAME}:2021"
    else
        bashio::log.warning "tailscale cert failed -- falling back to plain HTTP. Check that HTTPS certificates are enabled for your tailnet (DNS page of the admin console) and that this device's Tailscale connection is up."
    fi
fi

#
# Start donetick backend and save PID 
bashio::log.info "Starting Donetick backend..."

# Envirment variables:
# export VITE_APP_API_URL=http://host.docker.internal:2021

cd /app/core
# Start donetick backend and save PID 
export DT_ENV="selfhosted"

ls -lR /app/
./donetick &
PID1=$!




cleanup() {
    echo "Terminating processes..."
    kill $PID1 
}

# Trap SIGINT & SIGTERM to clean up before exiting
trap cleanup SIGINT SIGTERM

# Wait for both processes to exit
wait $PID1  

echo "Both processes have completed."
