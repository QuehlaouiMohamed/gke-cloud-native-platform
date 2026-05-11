#!/bin/bash

for i in {1..30}; do
  curl -s -H "Connection: close" http://34.65.43.25 | grep "Hot"
done

