#!/bin/bash

rm ./webserver/task_api.py
rm ./taskserver/task_api.py
rm ./taskserver/filemapper.py
rm ./taskserver/rpc.py

ln ./portal_cliet/task_api.py ./webserver/task_api.py
ln ./portal_cliet/task_api.py ./taskserver/task_api.py
ln ./portal_cliet/filemapper.py ./taskserver/filemapper.py
ln ./dockerbridge/py_client/rpc.py ./taskserver/rpc.py
