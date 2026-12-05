#!/bin/sh
#: Name:        InstallRClone.sh
#: Purpose:     This script will install the rclone utility
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       InstallRClone.sh [options]
#:              InstallRClone.sh [-h|--help]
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

if [ "${1}" != "" ]
then
	buildos="${1}"
fi

if [ "${buildos}" = "" ]
then
	BUILDOS="$(${HOME}/utilities/config/ExtractConfigValue.sh 'BUILDOS')"
else 
	BUILDOS="${buildos}"
fi

manager=""
options=""
tail_options=""
if [ "$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "PACKAGEMANAGER" | ${AWK} -F':' '{print $NF}')" = "apt" ]
then
	manager="${APT}"
	options="-o DPkg::Lock::Timeout=-1 -o Dpkg::Use-Pty=0 -qq -y"
elif [ "$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "PACKAGEMANAGER" | ${AWK} -F':' '{print $NF}')" = "apt-get" ]
then
	manager="${APT_GET}"
	options="-o DPkg::Lock::Timeout=-1 -o Dpkg::Use-Pty=0 -qq -y"
elif [ "$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "PACKAGEMANAGER" | ${AWK} -F':' '{print $NF}')" = "nala" ]
then
	manager="${HOME}/installation/nala_wrapper.sh"
	tail_options="-y"
elif [ "$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "PACKAGEMANAGER" | ${AWK} -F':' '{print $NF}')" = "aptitude" ]
then
        manager="${HOME}/installation/aptitude_wrapper.sh"
        options="-y -o Dpkg::Options::='--force-confdef' -o Dpkg::Options::='--force-confold'"
fi

export DEBIAN_FRONTEND=noninteractive
install_command="${manager} ${options} install "

cwd="$(${PWD})"

count="0"
while [ ! -f /usr/bin/rclone ] && [ "${count}" -lt "5" ]
do
	if [ "${manager}" != "" ]
	then
		if [ "${BUILDOS}" = "ubuntu" ]
		then
			if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'DATASTOREMOUNTTOOL:rclone:repo')" = "1" ] || [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'DATASTORETOOL:rclone:repo')" = "1" ]
			then
				eval ${install_command} rclone ${tail_options}
			fi
			if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'DATASTOREMOUNTTOOL:rclone:binary')" = "1" ] || [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'DATASTORETOOL:rclone:binary')" = "1" ]
			then
				eval ${install_command} unzip ${tail_options}
				cd /opt
				"${WGET}" https://downloads.rclone.org/rclone-current-linux-amd64.zip
    			"${UNZIP}" /opt/rclone*.zip
				"${CP}" rclone*amd64/rclone "${RCLONE}"
				cd ${cwd}
			fi
			if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'DATASTOREMOUNTTOOL:rclone:script')" = "1" ] || [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'DATASTORETOOL:rclone:script')" = "1" ]
			then
				"${CURL}" https://rclone.org/install.sh | /usr/bin/bash
				cd ${cwd}
			fi   
			if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'DATASTOREMOUNTTOOL:rclone:source')" = "1" ] || [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'DATASTORETOOL:rclone:source')" = "1" ]
			then
				${HOME}/installation/InstallGo.sh ${BUILDOS}
				cd /opt
				${HOME}/services/git/CloneRepository.sh "github" "rclone" "rclone"
				cd /opt/rclone
				"${GO}" build
				"${MV}" /opt/rclone/rclone "${RCLONE}"
				"${RM}" -r /opt/rclone
				cd ${cwd}
			fi
		fi	

		if [ "${BUILDOS}" = "debian" ]
		then
			if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'DATASTOREMOUNTTOOL:rclone:repo')" = "1" ] || [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'DATASTORETOOL:rclone:repo')" = "1" ]
			then
				eval ${install_command} rclone ${tail_options}
			fi
			if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'DATASTOREMOUNTTOOL:rclone:binary')" = "1" ] || [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'DATASTORETOOL:rclone:binary')" = "1" ]
			then
				eval ${install_command} unzip ${tail_options}
				cd /opt
				"${WGET}" https://downloads.rclone.org/rclone-current-linux-amd64.zip
    			"${UNZIP}" /opt/rclone*.zip
				"${CP}" rclone*amd64/rclone "${RCLONE}"
				cd ${cwd}
			fi
			if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'DATASTOREMOUNTTOOL:rclone:script')" = "1" ] || [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'DATASTORETOOL:rclone:script')" = "1" ]
			then
				"${CURL}" https://rclone.org/install.sh | /usr/bin/bash
				cd ${cwd}
			fi   
			if [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'DATASTOREMOUNTTOOL:rclone:source')" = "1" ] || [ "$(${HOME}/utilities/config/CheckBuildStyle.sh 'DATASTORETOOL:rclone:source')" = "1" ]
			then
				${HOME}/installation/InstallGo.sh ${BUILDOS}
				cd /opt
				${HOME}/services/git/CloneRepository.sh "github" "rclone" "rclone"
				cd /opt/rclone
				"${GO}" build
				"${MV}" /opt/rclone/rclone "${RCLONE}"
				"${RM}" -r /opt/rclone
				cd ${cwd}
			fi
		fi
	fi
	count="$((count + 1))"
done

if [ ! -x /usr/bin/rclone ] && [ "${count}" = "5" ]
then
	${HOME}/services/email/SendEmail.sh "INSTALLATION ERROR RCLONE" "I believe that rclone hasn't installed correctly, please investigate" "ERROR"
else
	"${TOUCH}" ${HOME}/runtime/installedsoftware/InstallRClone.sh	
fi
