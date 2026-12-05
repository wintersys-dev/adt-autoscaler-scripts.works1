#!/bin/sh
#: Name:        DeadOrAliveReverseProxies.sh
#: Purpose:     This will probe remote proxy machines and let us know if they are up or down
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       DeadOrAliveReverseProxies.sh [options]
#:              DeadOrAliveReverseProxies.sh [-h|--help]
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

if [ ! -d ${HOME}/logs/dead_or_alive_reverse_proxy ]
then
        "${MKDIR}" -p ${HOME}/logs/dead_or_alive_reverse_proxy  
fi

log_file="dead_or_alive_out"
err_file="dead_or_alive_err"

exec 1>>${HOME}/logs/dead_or_alive_reverse_proxy/${log_file}
exec 2>>${HOME}/logs/dead_or_alive_reverse_proxy/${err_file}

#This function is called whenever the script exits or completes to clean up the monitoring that we have set up

probe_by_curl()
{
        probecount="0"
        status="down"
        file="$(${HOME}/autoscaler/SelectHeadFile.sh)"
        while [ "${probecount}" -le "3" ] && [ "${status}" = "down" ]
        do
                if [ "$(${CURL} -s -m 20 --insecure -I "https://${ip}:443/${file}" 2>&1 | ${GREP} "HTTP" | ${GREP} -E "200|301|302|303|authenticate: Basic realm")" != "" ]
                then
                        status="up"
                else
                        status="down"
                        "${SLEEP}" 10
                fi
                probecount="$((probecount + 1))"
        done
        
        ip="$(${HOME}/services/server/GetServerPublicIPAddressByPrivateIPAddress.sh ${ip})"
        if [ "${status}" = "down" ]
        then
                "${ECHO}" "${0} $(${DATE}): ReverseProxy ${ip} was found to be offline because it couldn't be contacted using curl" 
                ${HOME}/autoscaler/RemoveIPFromDNS.sh ${ip}     
                ${HOME}/services/email/SendEmail.sh "IP ADDRESS REMOVED FROM DNS" "IP address of remote proxy IP address (${ip}) removed from DNS system due to an error" "ERROR"
        else
                ips="$(${HOME}/autoscaler/GetDNSIPs.sh)"
                if [ "$(${ECHO} ${ips} | ${GREP} ${ip})" = "" ]
                then
                        ${HOME}/autoscaler/AddIPToDNS.sh ${ip}
                fi
        fi
}

CLOUDHOST="$(${HOME}/utilities/config/ExtractConfigValue.sh 'CLOUDHOST')"
BUILD_IDENTIFIER="$(${HOME}/utilities/config/ExtractConfigValue.sh 'BUILDIDENTIFIER')"
REGION="$(${HOME}/utilities/config/ExtractConfigValue.sh 'REGION')"
AUTHENTICATOR_TYPE="$(${HOME}/utilities/config/ExtractConfigValue.sh 'AUTHENTICATORTYPE')"

if [ "${AUTHENTICATOR_TYPE}" != "wire-guard" ]
then
        dns_ips="$(${HOME}/autoscaler/GetDNSIPs.sh)"
        public_ips="$(${HOME}/services/server/GetServerPublicIPAddresses.sh "rp-${REGION}-${BUILD_IDENTIFIER}")"

        for ip in ${dns_ips}
        do
                if [ "$(${ECHO} ${public_ips} | ${GREP} ${ip})" = "" ]
                then
                       ${HOME}/autoscaler/RemoveIPFromDNS.sh ${ip}     
                fi
        done

        ips="$(${HOME}/services/server/GetServerPublicIPAddressByPrivateIPAddress.sh "rp-${REGION}-${BUILD_IDENTIFIER}")"

        for ip in ${ips}
        do
                probe_by_curl
        done
fi
