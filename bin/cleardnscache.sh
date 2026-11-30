#!/bin/bash

dscacheutil -flushcache;
sudo killall -HUP mDNSResponder;
sudo killall -9 mDNSResponder mDNSResponderHelper