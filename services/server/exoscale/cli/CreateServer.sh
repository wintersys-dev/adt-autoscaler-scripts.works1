#!/bin/sh
#: Name:        CreateServer.sh
#: Purpose:     Wintersys Agile Deployment Toolkit script (CreateServer.sh).
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       CreateServer.sh [options]
#:              CreateServer.sh [-h|--help]
###################################################################################
# License Agreement:
# This file is part of The Wintersys Agile Deployment Toolkit.
# The Agile Deployment Toolkit is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
# The Agile Deployment Toolkit is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
# You should have received a copy of the GNU General Public License
# along with The Agile Deployment Toolkit.  If not, see <http://gnu.org>.
if [ -r /home/homedir.dat ]; then
        HOME="$(cat /home/homedir.dat)"
        [ -r "${HOME}/utilities/config/Environment.sh" ] && . "${HOME}/utilities/config/Environment.sh"

if [ "${1}" = "-h" ] || [ "${1}" = "--help" ]
then
        "${GREP:-grep}" '^#:' "$0" | "${CUT:-cut}" -c 4-
        exit 0
fi

fi

export HOME="$(cat /home/homedir.dat)"

server_size="${1}"
server_name="${2}"

CLOUDHOST="$(${HOME}/utilities/config/ExtractConfigValue.sh 'CLOUDHOST')"
BUILD_IDENTIFIER="$(${HOME}/utilities/config/ExtractConfigValue.sh 'BUILDIDENTIFIER')"
BUILDOS="$(${HOME}/utilities/config/ExtractConfigValue.sh 'BUILDOS')"
BUILDOS_VERSION="$(${HOME}/utilities/config/ExtractConfigValue.sh 'BUILDOSVERSION')"
REGION="$(${HOME}/utilities/config/ExtractConfigValue.sh 'REGION')"
DDOS_PROTECTION="$(${HOME}/utilities/config/ExtractConfigValue.sh 'ENABLEDDOSPROTECTION')"
VPC_IP_RANGE="$(${HOME}/utilities/config/ExtractConfigValue.sh 'VPCIPRANGE')"
VPC_NAME="$(${HOME}/utilities/config/ExtractConfigValue.sh 'VPCNAME')"
BUILD_IDENTIFIER="$(${HOME}/utilities/config/ExtractConfigValue.sh 'BUILDIDENTIFIER')"
ACTIVE_FIREWALL="$(${HOME}/utilities/config/ExtractConfigValue.sh 'ACTIVEFIREWALLS')"
BUILD_FROM_SNAPSHOT="$(${HOME}/utilities/config/ExtractConfigValue.sh 'BUILDFROMSNAPSHOT')"
OS_CHOICE="$(${HOME}/services/server/GetOperatingSystemVersion.sh)"

SNAPSHOT_ID=""
if [ "${BUILD_FROM_SNAPSHOT}" = "1" ]
then
	SNAPSHOT_ID="$(${HOME}/utilities/config/ExtractConfigValue.sh 'SNAPSHOTID')"
fi

	template_visibility=" --template-visibility public "

	"${SED}" -i "s/XXXXWEBSERVER_HOSTNAMEXXXX/${server_name}/g" ${HOME}/runtime/cloud-init/webserver.yaml
	cloud_config="${HOME}/runtime/cloud-init/webserver.yaml"

	if [ "${BUILD_FROM_SNAPSHOT}" = "1" ] && [ "${SNAPSHOT_ID}" != "" ]
	then
		OS_CHOICE="${SNAPSHOT_ID}"
		template_visibility="--template-visibility private"
	fi
 
 	user_data="--cloud-init ${cloud_config}"

	firewall=""

	if [ "${ACTIVE_FIREWALL}" = "2" ] || [ "${ACTIVE_FIREWALL}" = "3" ]
	then
		firewall="--security-group adt-webserver-${BUILD_IDENTIFIER} "
	fi

	"${EXO}" compute instance create "${server_name}" --instance-type standard.${server_size}  ${firewall} --template "${OS_CHOICE}" ${template_visibility} --zone ${REGION} ${user_data}

	if [ "$(${EXO} compute private-network list -O json | ${JQ} -r '.[] | select (.name == "adt_private_net_'${REGION}'").id')" = "" ]
	then
		"${EXO}" compute private-network create adt_private_net_${REGION} --zone ${REGION} --start-ip 10.0.0.20 --end-ip 10.0.0.200 --netmask 255.255.255.0
	fi
	"${EXO}" compute instance private-network attach  ${server_name} adt_private_net_${REGION} --zone ${REGION}
