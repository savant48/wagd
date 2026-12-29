#!/bin/bash
# Ставить сайт на сервер з Docker і вмикає автооновлення. Запускати на самому сервері, повторно теж можна:
#   curl -fsSL https://raw.githubusercontent.com/savant48/wagd/master/site/install.sh | bash
# Якщо порт 80 зайнятий кимось іншим, скрипт каже ким і нічого не змінює.
set -euo pipefail

main() {
    local dir="$HOME/docker/rmf-site"
    for tool in docker git curl ss crontab; do
        command -v "$tool" >/dev/null || { echo "Немає програми $tool, нічого не змінюю."; exit 1; }
    done
    if ! docker info >/dev/null 2>&1; then echo "Docker недоступний цьому користувачу, нічого не змінюю."; exit 1; fi
    if [ -n "$(docker ps -q --filter label=com.docker.compose.project=rmf-site)" ]; then
        echo "Сайт уже стоїть, оновлюю."
    elif [ -n "$(ss -Hltn 'sport = :80')" ]; then
        echo "Порт 80 зайнятий, нічого не змінюю. Там:"
        docker ps --filter publish=80 --format 'контейнер {{.Names}} ({{.Image}})'
        ss -Hltnp 'sport = :80'
        curl -sI -m 5 http://127.0.0.1/ | head -5 || true
        exit 1
    fi

    mkdir -p "$dir/conf"
    cat > "$dir/conf/default.conf" <<'CONF'
server {
    listen 80;
    server_tokens off;
    root /srv/repo/site/html;
    index index.html;
    charset utf-8;
    add_header Cache-Control "no-cache";
    location / { try_files $uri $uri/ =404; }
}
CONF
    cat > "$dir/docker-compose.yml" <<'YML'
name: rmf-site
services:
  web:
    image: nginx:alpine
    restart: unless-stopped
    ports: ["80:80"]
    volumes:
      - ./repo:/srv/repo:ro
      - ./conf:/etc/nginx/conf.d:ro
YML
    # Its own copy outside the repository: the hourly run takes only the pages from GitHub, no commands.
    cat > "$dir/update.sh" <<'UPD'
#!/bin/bash
# Бере site/html з master; поки сайту там немає, з гілки, де його роблять.
set -euo pipefail
cd "$(dirname "$0")"
[ -d repo/.git ] || {
    git init -q repo
    git -C repo remote add origin https://github.com/savant48/wagd.git
    git -C repo sparse-checkout set --no-cone /site/html/
}
for branch in master claude/addon-overview; do
    git -C repo fetch -q --depth 1 --filter=blob:none origin "$branch" || continue
    if git -C repo ls-tree -r --name-only FETCH_HEAD site/html | grep -qx site/html/index.html; then
        git -C repo -c advice.detachedHead=false checkout -q -f --detach FETCH_HEAD
        echo "$(date '+%F %T') $branch $(git -C repo rev-parse --short HEAD)"
        exit 0
    fi
done
echo "$(date '+%F %T') сайту в репозиторії не знайдено, лишаю, що є"
exit 1
UPD
    bash "$dir/update.sh"
    (cd "$dir" && docker compose up -d --wait --force-recreate </dev/null)
    # The schedule is read whole first, so that nothing else in it is lost.
    local jobs
    jobs=$(crontab -l 2>/dev/null || true)
    [ -z "$jobs" ] || printf '%s\n' "$jobs" > "$dir/crontab.before"
    jobs=$(printf '%s\n' "$jobs" | grep -vF 'rmf-site/update.sh' || true)
    printf '%s\n' ${jobs:+"$jobs"} '23 * * * * bash $HOME/docker/rmf-site/update.sh >$HOME/docker/rmf-site/update.log 2>&1' | crontab -
    sleep 1
    curl -fsS -o /dev/null http://127.0.0.1/
    echo "Сайт працює. У домашній мережі: http://$(hostname -I | cut -d' ' -f1)/"
    echo "Нову версію забирає сам, раз на годину."
}

main
