1.Framework Overview

Framework

Core
Remote
Capture
Network
Traffic
OVS
Report

2.Naming Convention

Prefix        Meaning
framework_   Framework
node_        Remote Node
attacker_    Attacker
ids_         IDS
capture_     Packet Capture
traffic_     Traffic Generation
network_     Measurements
ovs_         Open vSwitch
report_      Reporting


3. Function Specification

Module

Capture

Description

Start remote packet capture.

Prototype

capture_start NODE INTERFACE FILE [FILTER]

Arguments

NODE

Logical node name

INTERFACE

Network interface

FILE

Remote capture filename

FILTER

Optional tcpdump filter

Returns

0 Success

1 Failure

Output

None

Side Effects

Creates:

FILE

FILE.pid


network_packet_loss()
Module

Network

Description

Measure packet loss.

Prototype

network_packet_loss NODE TARGET [COUNT]

Returns

Packet loss percentage


4. Error Codes
0 Success

10 Configuration Error

20 SSH Error

30 Capture Error

40 Traffic Error

50 OVS Error

60 Report Error


5. Directory Contract
capture_start()

↓

REMOTE_CAPTURE_DIR

capture_fetch()

↓

CAPTURE_DIR_RUN


6. Module Dependency
Validation

↓

Capture API

↓

SSH API

↓

Linux


