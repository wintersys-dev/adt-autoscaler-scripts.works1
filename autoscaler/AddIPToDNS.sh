#!/bin/sh
#: Name:        AddIPToDNS.sh
#: Purpose:     This script will take an ip address as a parameter and using the AddRecord.sh script
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       AddIPToDNS.sh [options]
#:              AddIPToDNS.sh [-h|--help]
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

if [ ! -d ${HOME}/logs/add_ip_to_dns ]
then
        "${MKDIR}" -p ${HOME}/logs/add_ip_to_dns 
fi

log_file="ip_out_$(${DATE} | ${SED} 's/ //g')"
err_file="ip_err_$(${DATE} | ${SED} 's/ //g')"

exec 1>>${HOME}/logs/add_ip_to_dns/${log_file}
exec 2>>${HOME}/logs/add_ip_to_dns/${err_file}

WEBSITE_URL="$(${HOME}/utilities/config/ExtractConfigValue.sh 'WEBSITEURL')"
DNS_CHOICE="$(${HOME}/utilities/config/ExtractConfigValue.sh 'DNSCHOICE')"
DNS_SECURITY_KEY="$(${HOME}/utilities/config/ExtractConfigValues.sh 'DNSSECURITYKEY' stripped | "${SED}" 's/ /:/g')"
DNS_USERNAME="$(${HOME}/utilities/config/ExtractConfigValue.sh 'DNSUSERNAME')"
CLOUDHOST="$(${HOME}/utilities/config/ExtractConfigValue.sh 'CLOUDHOST')"

if [ "$(${HOME}/services/datastore/config/wrapper/ListFromDatastore.sh "config" "INSTALLED_SUCCESSFULLY")" = "" ]
then
	exit
fi

#Get the ip address which has been passed as a parameter and check it
ip="${1}"
ipcheck="$(${HOME}/services/server/GetServerPrivateIPAddressByPublicIPAddress.sh ${ip})"

#If the ip address checks out we can begin the process of adding it
if [ "${ipcheck}" != "" ]
then
	#Add the ip address to the DNS provider. Once this is done, the webserver should be online then.
	#zonename="$(/bin/echo ${WEBSITE_URL} | /usr/bin/awk -F'.' '{$1=""}1' | /bin/sed 's/^ //g' | /bin/sed 's/ /./g')"
	#zoneid="$(${HOME}/services/dns/GetZoneID.sh "${zonename}" "${DNS_USERNAME}" "${DNS_SECURITY_KEY}" "${DNS_CHOICE}")"
	if [ "$(${HOME}/services/dns/GetRecordID.sh "${WEBSITE_URL}" "${ip}")" != "" ]
	then    
		${HOME}/services/dns/DeleteRecordByIP.sh "${WEBSITE_URL}" "${ip}"
	fi
	${HOME}/services/dns/AddRecord.sh "${WEBSITE_URL}" "${ip}"
fi
