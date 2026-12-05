#!/bin/sh
#: Name:        ProcessScalingEvents.sh
#: Purpose:     Wintersys Agile Deployment Toolkit script (ProcessScalingEvents.sh).
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       ProcessScalingEvents.sh [options]
#:              ProcessScalingEvents.sh [-h|--help]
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

REGION="$(${HOME}/utilities/config/ExtractConfigValue.sh 'REGION')"
CLOUDHOST="$(${HOME}/utilities/config/ExtractConfigValue.sh 'CLOUDHOST')"
BUILD_IDENTIFIER="$(${HOME}/utilities/config/ExtractConfigValue.sh 'BUILDIDENTIFIER')"
webserver_public_ips="$(${HOME}/services/server/GetServerPublicIPAddresses.sh "ws-${REGION}-${BUILD_IDENTIFIER}")"
webserver_ips="$(${HOME}/services/server/GetServerPrivateIPAddresses.sh "ws-${REGION}-${BUILD_IDENTIFIER}")"

autoscaler_no="$(${HOSTNAME} | ${AWK} -F'-' '{print $2}')"


webserver_names=""
for ip in ${webserver_public_ips}
do
        webserver_names="${webserver_names} $(${HOME}/services/server/GetServerName.sh ${ip} | ${GREP} -v '\-init\-')"
done

no_running_webservers="0"
for webserver_name in ${webserver_names}
do
        webserver_no="$(${ECHO} ${webserver_name} | ${SED} -e "s/.*${BUILD_IDENTIFIER}-//g" -e 's/-.*//g')"
        if [ "${webserver_no}" = "${autoscaler_no}" ]
        then
                no_running_webservers="$((no_running_webservers + 1))"
        fi
done

if [ -f ${HOME}/runtime/scaling/scaling.conf-incoming ]
then
        required_no_webservers="$(${GREP} "Autoscaler ${autoscaler_no}" ${HOME}/runtime/scaling/scaling.conf-incoming | ${AWK} '{print $7}')"
else
	if [ -f ${HOME}/runtime/scaling/scaling.conf ]
	then
	        required_no_webservers="$(${GREP} "Autoscaler ${autoscaler_no}" ${HOME}/runtime/scaling/scaling.conf | ${AWK} '{print $7}')"
			if [ "${required_no_webservers}" = "${no_running_webservers}" ]
			then
				exit
			fi
	fi
fi

no_webservers_delta="$((required_no_webservers - no_running_webservers))"
no_webservers_to_destroy=""
no_webservers_to_provision=""

if [ "${no_webservers_delta}" -lt "0" ]
then
        no_webservers_to_destroy="$(${ECHO} ${no_webservers_delta} | ${SED} 's/^-//')"
else
        no_webservers_to_provision="${no_webservers_delta}"
fi

if [ "${no_webservers_to_destroy}" != "" ]
then
        active_webservers="$(${LS} ${HOME}/runtime/scaling/active_scaled_webservers/public_ips)"
        webservers_to_destroy_ips="$(${ECHO} "${active_webservers}" | ${TR} '\n' ' ' | "${CUT}" -d' ' -f1-${no_webservers_to_destroy})"
        for webserver_to_destroy_ip in ${webservers_to_destroy_ips}
        do
                ${HOME}/autoscaler/RemoveIPFromDNS.sh ${webserver_to_destroy_ip}
                ${HOME}/services/server/TerminateServer.sh ${webserver_to_destroy_ip}
        done
fi

if [ "${no_webservers_to_provision}" != "" ]
then
    provisioned_webserver_no="0"
	pids=""
	"${RM}" ${HOME}/runtime/scaling/SCALING_ENABLED
	
	while [ "${provisioned_webserver_no}" -le "$((no_webservers_to_provision - 1))" ]
	do
		provisioned_webserver_no="$((provisioned_webserver_no + 1))"
		${HOME}/autoscaler/BuildWebserver.sh ${provisioned_webserver_no} &
		pids="${pids} $!"
  		"${SLEEP}" 10
	done
	
	for pid in ${pids}
	do
		wait ${pid}
	done

	if [ -f ${HOME}/runtime/scaling/scaling.conf-incoming ]
	then
		"${MV}" ${HOME}/runtime/scaling/scaling.conf-incoming ${HOME}/runtime/scaling/scaling.conf
	fi
	
	"${TOUCH}" ${HOME}/runtime/scaling/SCALING_ENABLED

fi
