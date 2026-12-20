#!/usr/bin/with-contenv bash
scriptVersion="1.5.5"
SMA_PATH="/usr/local/sma"

if [ -f /config/setup_version.txt ]; then
  source /config/setup_version.txt
  if [ "$scriptVersion" == "$setupversion" ]; then
    if apk --no-cache list | grep installed | grep opus-tools | read; then
      echo "Setup was previously completed, skipping..."
      exit
    fi
  fi
fi
echo "setupversion=$scriptVersion" > /config/setup_version.txt

set -euo pipefail

echo "*** install packages ***" && \
apk add -U --upgrade --no-cache \
  tidyhtml \
  musl-locales \
  musl-locales-lang \
  flac \
  jq \
  xq \
  git \
  gcc \
  g++ \
  ffmpeg \
  imagemagick \
  opus-tools \
  opustags \
  python3-dev \
  libc-dev \
  llvm-dev \
  libffi-dev \
  uv \
  parallel \
  npm && \
echo "*** install freyr client ***" && \
apk add --no-cache -X https://dl-cdn.alpinelinux.org/alpine/edge/testing atomicparsley && \
npm install -g miraclx/freyr-js &&\
echo "*** install python packages ***" && \
uv pip install --system --upgrade --no-cache-dir --break-system-packages \
  jellyfish \
  beautifulsoup4 \
  yq \
  pyxDamerauLevenshtein \
  pyacoustid \
  requests \
  colorama \
  python-telegram-bot \
  pylast \
  mutagen \
  r128gain \
  tidal-dl \
  deemix \
  langdetect \
  apprise && \
echo "*** install nightly yt-dlp ***" && \
uv pip install --system --upgrade --no-cache-dir --break-system-packages --pre "yt-dlp[default]" && \
echo "*** install beets dependencies ***" && \
uv pip install --system --upgrade --no-cache-dir --break-system-packages \
  filetype \
  lap \
  numpy \
  packaging \
  platformdirs \
  requests-ratelimiter && \
echo "*** install beets without the problematic replaygain plugin dependencies ***" && \
uv pip install --system --upgrade --no-cache-dir --break-system-packages --pre --no-deps beets \
  confuse \
  mediafile \
  munkres \
  musicbrainzngs \
  pyyaml \
  unidecode && \
echo "*** install deno ***" && \
apk add --no-cache deno \
  --repository=https://dl-cdn.alpinelinux.org/alpine/edge/community \
  --repository=https://dl-cdn.alpinelinux.org/alpine/edge/main && \
echo "*** install deno done ***" && \
deno --version
echo "************ setup SMA ************"
if [ -d "${SMA_PATH}"  ]; then
  rm -rf "${SMA_PATH}"
fi
echo "************ download repo ************" && \
git clone --depth 1 https://github.com/mdhiggins/sickbeard_mp4_automator.git ${SMA_PATH} && \
echo "************ create logging file ************" && \
touch ${SMA_PATH}/config/sma.log && \
chgrp users ${SMA_PATH}/config/sma.log && \
chmod g+w ${SMA_PATH}/config/sma.log && \
echo "************ install pip dependencies ************" && \
uv pip install --system --break-system-packages -r ${SMA_PATH}/setup/requirements.txt

mkdir -p /custom-services.d/python /config/extended

# Silence GNU Parallel citation notice
mkdir -p ~/.parallel && touch ~/.parallel/will-cite

parallel ::: \
  'echo "Download QueueCleaner service..." && curl -sfL https://raw.githubusercontent.com/rairulyle/arr-scripts/main/universal/services/QueueCleaner -o /custom-services.d/QueueCleaner && echo "Done"' \
  'echo "Download AutoConfig service..." && curl -sfL https://raw.githubusercontent.com/rairulyle/arr-scripts/main/lidarr/AutoConfig.service.bash -o /custom-services.d/AutoConfig && echo "Done"' \
  'echo "Download Video service..." && curl -sfL https://raw.githubusercontent.com/rairulyle/arr-scripts/main/lidarr/Video.service.bash -o /custom-services.d/Video && echo "Done"' \
  'echo "Download Tidal Video Downloader service..." && curl -sfL https://raw.githubusercontent.com/rairulyle/arr-scripts/main/lidarr/TidalVideoDownloader.bash -o /custom-services.d/TidalVideoDownloader && echo "Done"' \
  'echo "Download Audio service..." && curl -sfL https://raw.githubusercontent.com/rairulyle/arr-scripts/main/lidarr/Audio.service.bash -o /custom-services.d/Audio && echo "Done"' \
  'echo "Download AutoArtistAdder service..." && curl -sfL https://raw.githubusercontent.com/rairulyle/arr-scripts/main/lidarr/AutoArtistAdder.bash -o /custom-services.d/AutoArtistAdder && echo "Done"' \
  'echo "Download UnmappedFilesCleaner service..." && curl -sfL https://raw.githubusercontent.com/rairulyle/arr-scripts/main/lidarr/UnmappedFilesCleaner.bash -o /custom-services.d/UnmappedFilesCleaner && echo "Done"' \
  'echo "Download ARLChecker service..." && curl -sfL https://raw.githubusercontent.com/rairulyle/arr-scripts/main/lidarr/python/ARLChecker.py -o /custom-services.d/python/ARLChecker.py && curl -sfL https://raw.githubusercontent.com/rairulyle/arr-scripts/main/lidarr/ARLChecker -o /custom-services.d/ARLChecker && echo "Done"' \
  'echo "Download Script Functions..." && curl -sfL https://raw.githubusercontent.com/rairulyle/arr-scripts/main/universal/functions.bash -o /config/extended/functions && echo "Done"' \
  'echo "Download PlexNotify script..." && curl -sfL https://raw.githubusercontent.com/rairulyle/arr-scripts/main/lidarr/PlexNotify.bash -o /config/extended/PlexNotify.bash  && echo "Done"' \
  'echo "Download SMA config..." && curl -sfL https://raw.githubusercontent.com/rairulyle/arr-scripts/main/lidarr/sma.ini -o /config/extended/sma.ini  && echo "Done"' \
  'echo "Download LyricExtractor script..." && curl -sfL https://raw.githubusercontent.com/rairulyle/arr-scripts/main/lidarr/LyricExtractor.bash -o /config/extended/LyricExtractor.bash && echo "Done"' \
  'echo "Download ArtworkExtractor script..." && curl -sfL https://raw.githubusercontent.com/rairulyle/arr-scripts/main/lidarr/ArtworkExtractor.bash -o /config/extended/ArtworkExtractor.bash && echo "Done"' \
  'echo "Download Beets Tagger script..." && curl -sfL https://raw.githubusercontent.com/rairulyle/arr-scripts/main/lidarr/BeetsTagger.bash -o /config/extended/BeetsTagger.bash && echo "Done"'


if [ ! -f /config/extended/beets-config.yaml ]; then
	echo "Download Beets config..."
	curl -sfL "https://raw.githubusercontent.com/rairulyle/arr-scripts/main/lidarr/beets-config.yaml" -o /config/extended/beets-config.yaml
	echo "Done"
fi

if [ ! -f /config/extended/beets-config-lidarr.yaml ]; then
	echo "Download Beets lidarr config..."
	curl -sfL "https://raw.githubusercontent.com/rairulyle/arr-scripts/main/lidarr/beets-config-lidarr.yaml" -o /config/extended/beets-config-lidarr.yaml
	echo "Done"
fi

# Beets only queries MusicBrainz when its plugin is listed. To opt out, set "disabled_plugins: musicbrainz" in the config.
enableBeetsMusicbrainz () {
	if ! grep -q '^plugins:' "$1" || grep -Eq '^(plugins:[^#]*|[[:space:]]*-[[:space:]]*)\bmusicbrainz\b' "$1"; then
		echo "Beets musicbrainz plugin already enabled in $1"
	elif grep -Eq '^plugins:[[:space:]]*(\[|[[:alnum:]])' "$1" && \
		sed -i -E -e 's/^(plugins:[[:space:]]*)\[/\1[musicbrainz, /' -e 's/^(plugins:[[:space:]]*)([[:alnum:]])/\1musicbrainz \2/' "$1"; then
		echo "Enabled the Beets musicbrainz plugin in $1"
	else
		echo "WARNING: Add musicbrainz to the plugins in $1, Beets cannot match albums without it"
	fi
	if ! grep -q '^musicbrainz:' "$1"; then
		printf '\nmusicbrainz:\n    genres: yes\n    data_source_mismatch_penalty: 0.0\n' >> "$1" || \
			echo "WARNING: Set genres to yes and data_source_mismatch_penalty to 0.0 for musicbrainz in $1, Beets may reject good matches without it"
	fi
}

# YAML reads "None" as text, so failed Last.fm lookups replaced every genre with it.
preserveBeetsGenres () {
	if ! sed -n '/^lastgenre:/,/^[^[:space:]#]/p' "$1" | grep -Eq '^[[:space:]]+fallback:[[:space:]]*None[[:space:]]*$'; then
		return
	fi
	if sed -i -E '/^lastgenre:/,/^[^[:space:]#]/{s/^([[:space:]]+fallback:[[:space:]]*)None[[:space:]]*$/\1null/;s/^([[:space:]]+force:[[:space:]]*)yes\b/\1no/}' "$1"; then
		echo "Beets now keeps existing genres in $1"
	else
		echo "WARNING: Set fallback to null and force to no for lastgenre in $1, Beets overwrites genres without it"
	fi
}

for beetsConfig in /config/extended/beets-config.yaml /config/extended/beets-config-lidarr.yaml; do
	enableBeetsMusicbrainz "$beetsConfig"
	preserveBeetsGenres "$beetsConfig"
done

if [ ! -f /config/extended/deemix_config.json ]; then
  echo "Download Deemix config..."
  curl -sfL "https://raw.githubusercontent.com/rairulyle/arr-scripts/main/lidarr/deemix_config.json" -o /config/extended/deemix_config.json
  echo "Done"
fi

if [ ! -f /config/extended/tidal-dl.json ]; then
  echo "Download Tidal config..."
  curl -sfL "https://raw.githubusercontent.com/rairulyle/arr-scripts/main/lidarr/tidal-dl.json" -o /config/extended/tidal-dl.json
  echo "Done"
fi

if [ ! -f /config/extended/beets-genre-whitelist.txt ]; then
	echo "Download beets-genre-whitelist.txt..."
	curl -sfL https://raw.githubusercontent.com/rairulyle/arr-scripts/main/lidarr/beets-genre-whitelist.txt -o /config/extended/beets-genre-whitelist.txt
	echo "Done"
fi

if [ ! -f /config/extended.conf ]; then
	echo "Download Extended config..."
	curl -sfL https://raw.githubusercontent.com/rairulyle/arr-scripts/main/lidarr/extended.conf -o /config/extended.conf
	chmod 777 /config/extended.conf
	echo "Done"
fi

chmod 777 -R /config/extended
chmod 777 -R /root

if [ -f /custom-services.d/scripts_init.bash ]; then
   # user misconfiguration detected, sleeping...
   sleep infinity
fi
exit
