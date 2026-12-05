#!/bin/sh
#: Name:        MonitorForWebsiteDeath.sh
#: Purpose:     Wintersys Agile Deployment Toolkit script (MonitorForWebsiteDeath.sh).
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       MonitorForWebsiteDeath.sh [options]
#:              MonitorForWebsiteDeath.sh [-h|--help]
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
HOME="$(cat /home/homedir.dat)"
[ -r "${HOME}/utilities/config/Environment.sh" ] && . "${HOME}/utilities/config/Environment.sh"

if [ "${1}" = "-h" ] || [ "${1}" = "--help" ]
then
        "${GREP:-grep}" '^#:' "$0" | "${CUT:-cut}" -c 4-
        exit 0
fi

CLOUDHOST="$(${HOME}/utilities/config/ExtractConfigValue.sh 'CLOUDHOST')"

check_if_webserver_online()
{
        active_webserver_ip="${1}"
        headfile="$(${HOME}/autoscaler/SelectHeadFile.sh)"
        active_webserver_public_ip="$(${HOME}/services/server/GetServerPublicIPAddressByPrivateIPAddress.sh ${active_webserver_ip})"

        count="0"
        while [ "${count}" -lt "5" ] && [ "$(${HOME}/utilities/status/CheckWebsiteOnlineStatus.sh ${active_webserver_ip}/${headfile})" = "failure" ]
        do
                count="$((count + 1))"
        done
        online="success"
        if [ "${count}" != "0" ] && [ "$(${HOME}/utilities/status/CheckWebsiteOnlineStatus.sh ${active_webserver_ip}/${headfile})" = "failure" ]
        then
                
                active_webserver_public_ip="$(${HOME}/services/server/GetServerPublicIPAddressByPrivateIPAddress.sh ${active_webserver_ip})"

                "${TOUCH}" ${HOME}/runtime/scaling/active_scaled_webservers/termination_attempts.dat
                
                no_termination_attempts="$(${GREP} "${active_webserver_public_ip}" ${HOME}/runtime/scaling/active_scaled_webservers/termination_attempts.dat | ${WC} -l)"

                if [ "${no_termination_attempts}" = "3" ]
                then
                        "${SED}" -i "/${active_webserver_public_ip}/d" ${HOME}/runtime/scaling/active_scaled_webservers/termination_attempts.dat
                        if [ -f ${HOME}/runtime/scaling/active_scaled_webservers/public_ips/${active_webserver_public_ip} ]
                        then
                                "${RM}" ${HOME}/runtime/scaling/active_scaled_webservers/public_ips/${active_webserver_public_ip}
                        fi
                
                        if [ -f ${HOME}/runtime/scaling/active_scaled_webservers/private_ips/${active_webserver_ip} ]
                        then
                                "${RM}" ${HOME}/runtime/scaling/active_scaled_webservers/private_ips/${active_webserver_ip}
                        fi
                        ${HOME}/autoscaler/RemoveIPFromDNS.sh ${active_webserver_public_ip}
                        ${HOME}/services/server/TerminateServer.sh ${active_webserver_public_ip}

                        if [ "$(${HOME}/utilities/config/ExtractConfigValue.sh 'DATABASEINSTALLATIONTYPE')" = "DBaaS" ] && [ "$(${HOME}/utilities/config/CheckConfigValue.sh BUILDMACHINEVPC:0)" = "1" ]
                        then
                                ${HOME}/services/dbaas/AdjustDBaaSFirewall.sh ${public_ip_address}
                        fi
                else
                        "${ECHO}" "${active_webserver_public_ip}" >> ${HOME}/runtime/scaling/active_scaled_webservers/termination_attempts.dat
                fi
                online="failure"
        fi

        if [ "${online}" = "success" ]
        then
                dns_ips="$(${HOME}/autoscaler/GetDNSIPs.sh)"
                if [ "$(${ECHO} ${dns_ips} | ${GREP} ${active_webserver_public_ip})" = "" ]
                then
                        ${HOME}/autoscaler/AddIPToDNS.sh ${active_webserver_public_ip}
                fi
        fi
}

if [ -f ${HOME}/runtime/POTENTIAL_STALLED_BUILD:* ]
then
        stalled_webserver_build_ips="$(${FIND} ${HOME}/runtime/POTENTIAL_STALLED_BUILD:* -mmin +30 -type f | ${AWK} -F':' '{print $NF}')"

        #Any machine that takes longer than 30 minutes to build is considered a stalled build and should be destroyed
        for stalled_webserver_build_ip in ${stalled_webserver_build_ips}
        do
                ${HOME}/services/server/TerminateServer.sh ${stalled_webserver_build_ip}
        done
fi

active_webserver_ips="$(${LS} ${HOME}/runtime/scaling/active_scaled_webservers/private_ips)"
for active_webserver_ip in ${active_webserver_ips}
do
        check_if_webserver_online ${active_webserver_ip} &
        pids="${pids} $!"
        "${SLEEP}" 5

        for pid in ${pids}
        do
                wait ${pid}
        done

        if [ -f ${HOME}/runtime/WEBSITE_MONITORING_ACTIVE ]
        then
                "${RM}" ${HOME}/runtime/WEBSITE_MONITORING_ACTIVE
        fi
done
