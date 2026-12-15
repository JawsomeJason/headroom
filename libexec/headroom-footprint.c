/* headroom-footprint: sum the physical footprint (resident + compressed, as
 * Activity Monitor shows) of processes whose name or executable path matches
 * an ERE (Claude Code's proc_name is its version number, so the path matters). macOS only.
 * Usage: headroom-footprint REGEX   -> prints bytes */
#include <libproc.h>
#include <regex.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/resource.h>

int main(int argc, char **argv) {
	regex_t re;
	if (argc != 2 || regcomp(&re, argv[1], REG_EXTENDED | REG_NOSUB)) {
		fprintf(stderr, "usage: headroom-footprint REGEX\n");
		return 2;
	}
	int bytes = proc_listpids(PROC_ALL_PIDS, 0, NULL, 0);
	pid_t *pids = malloc(bytes);
	if (!pids)
		return 1;
	int n = proc_listpids(PROC_ALL_PIDS, 0, pids, bytes) / (int)sizeof(pid_t);
	unsigned long long total = 0;
	char name[256], path[PROC_PIDPATHINFO_MAXSIZE];
	for (int i = 0; i < n; i++) {
		struct rusage_info_v4 ru;
		if (pids[i] == 0)
			continue;
		int named = proc_name(pids[i], name, sizeof name) > 0 && !regexec(&re, name, 0, NULL, 0);
		int pathed = proc_pidpath(pids[i], path, sizeof path) > 0 && !regexec(&re, path, 0, NULL, 0);
		if (!named && !pathed)
			continue;
		if (proc_pid_rusage(pids[i], RUSAGE_INFO_V4, (rusage_info_t *)&ru) == 0)
			total += ru.ri_phys_footprint;
	}
	printf("%llu\n", total);
	return 0;
}
