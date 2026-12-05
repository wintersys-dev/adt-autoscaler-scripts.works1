#!/bin/sh
#: Name:        RecordNumberOfWebserversRunning.sh
#: Purpose:     Wintersys Agile Deployment Toolkit script (RecordNumberOfWebserversRunning.sh).
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       RecordNumberOfWebserversRunning.sh [options]
#:              RecordNumberOfWebserversRunning.sh [-h|--help]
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

if [ "$(${HOME}/utilities/config/CheckConfigValue.sh INSTALLMONITORINGGEAR:1)" = "1" ]
then
	CLOUDHOST="$(${HOME}/utilities/config/ExtractConfigValue.sh 'CLOUDHOST')"
	BUILD_IDENTIFIER="$(${HOME}/utilities/config/ExtractConfigValue.sh 'BUILDIDENTIFIER')"
	REGION="$(${HOME}/utilities/config/ExtractConfigValue.sh 'REGION')"

	noprovisioned="$(${HOME}/services/server/GetServerPublicIPAddresses.sh "ws-${REGION}-${BUILD_IDENTIFIER}" ${CLOUDHOST} | ${TR} '\n' ' ' | "${WC}" -w)"
	noactive="$(${HOME}/autoscaler/GetDNSIPs.sh | ${WC} -w)"

	if [ "${no_active}" = "" ]
	then
		no_active="0"
	fi

	if [ ! -d ${HOME}/logs/monitoring ]
	then
		"${MKDIR}" -p ${HOME}/logs/monitoring
	fi

	"${ECHO}" "###############################$(${DATE})##################################################################" >> ${HOME}/logs/monitoring/WebserverHistory.log
	"${ECHO}" "The number of webserver IP addresses registered with the DNS system at this time is ${no_active} online machines" >> ${HOME}/logs/monitoring/WebserverHistory.log
	"${ECHO}" "The number of webserver machines that have been provisioned at this time is: ${noprovisioned} allocated machines" >> ${HOME}/logs/monitoring/WebserverHistory.log
fi
