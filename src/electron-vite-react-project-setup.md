Initial setup commands:

```sh
_APPLICATION_NAME="my-app" \
&& npm create vite@latest "${_APPLICATION_NAME}" -- --template react \
&& cd ./"${_APPLICATION_NAME}" \
&& npm install \
&& npm install electron electron-builder --save-dev
```
