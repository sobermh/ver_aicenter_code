#!/bin/bash

rm ./webserver/task_api.py
rm ./taskserver/task_api.py
rm ./taskserver/filemapper.py

ln ./portal_cliet/task_api.py ./webserver/task_api.py
ln ./portal_cliet/task_api.py ./taskserver/task_api.py
ln ./portal_cliet/filemapper.py ./taskserver/filemapper.py
