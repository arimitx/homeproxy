/*
 * SPDX-License-Identifier: GPL-2.0-only
 */

export function groupActive(row, udp) {
	return row.enabled !== '0' && (udp || row.network !== 'udp');
}

/* An empty table uses the regular client, including its cache and reload path. */
export function getRoutingPolicy(uci) {
	const cfg = uci.get_all('homeproxy', 'config') || {};
	const mode = cfg.routing_mode || 'bypass_mainland_china';
	if (!(mode in ['bypass_mainland_china', 'proxy_mainland_china', 'gfwlist', 'global', 'custom']))
		die('Invalid routing mode');
	const udp = cfg.proxy_mode !== 'redirect' && (cfg.main_udp_node || 'nil') !== 'nil';
	let groups = false;

	if (mode === 'bypass_mainland_china' && cfg.group_rules_enabled === '1' &&
	    cfg.main_node && cfg.main_node !== 'nil') {
		uci.foreach('homeproxy', 'group_rule', (row) => {
			if (groupActive(row, udp))
				groups = true;
		});
	}

	return { mode, groups, udp };
}
