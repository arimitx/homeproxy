/*
 * SPDX-License-Identifier: GPL-2.0-only
 */

import { groupActive } from 'routing_policy';

export function getGroupRulesetURL(name) {
	const parts = type(name) === 'string' ? match(name, /^(geoip|geosite)-[a-z0-9!@-]{1,96}$/) : null;
	/* Compare the entire match: a line ending can also satisfy '$'. */
	if (!parts || parts[0] !== name)
		return null;

	return `https://cdn.jsdelivr.net/gh/SagerNet/sing-${parts[1]}@rule-set/${name}.srs`;
}

function groupPriority(value, section) {
	if (value == null)
		return 2147483648;
	if (type(value) !== 'string' || match(value, /^[1-9][0-9]{0,9}$/)?.[0] !== value || int(value) > 2147483647)
		die(`Invalid group priority in ${section}`);
	return int(value);
}

export function getGroupRules(uci, udp_enabled) {
	const rules = [];
	const names = { fallback: true };

	uci.foreach('homeproxy', 'group_rule', (cfg) => {
		if (!groupActive(cfg, udp_enabled))
			return;

		const section = cfg['.name'];
		if ((cfg.enabled ?? '1') !== '1')
			die(`Invalid group rule: ${section}`);

		let network = cfg.network ?? 'tcp';
		if (!(network in ['tcp', 'udp', 'both']))
			die(`Invalid group network in ${section}`);
		if (!udp_enabled)
			network = 'tcp';

		const name = type(cfg.name) === 'string' ? trim(cfg.name) : '';
		if (!name || name !== cfg.name || match(name, /[[:cntrl:]]/) || names[lc(name)])
			die(`Invalid or duplicate group name in ${section}`);
		names[lc(name)] = true;

		if (!getGroupRulesetURL(cfg.ruleset))
			die(`Invalid rule-set name for group ${name}`);

		const rule = {
			name, network, ruleset: cfg.ruleset,
			priority: groupPriority(cfg.priority, section), order: length(rules)
		};
		if (cfg.node === 'direct-out') {
			rule.outbound = 'direct-out';
		} else {
			if (type(cfg.node) !== 'string' || cfg.node in ['nil', 'same', 'urltest'] ||
			    match(cfg.node, /^[A-Za-z0-9_]+$/)?.[0] !== cfg.node)
				die(`Invalid node for group ${name}`);

			/* Missing subscribed nodes are handled by the generator's fallback. */
			const node_type = uci.get('homeproxy', cfg.node);
			if (node_type && node_type !== 'node')
				die(`Invalid node for group ${name}`);
			rule.node = cfg.node;
		}
		push(rules, rule);
	});

	/* Only user rows are sortable. Mainland bypass happens in nftables. */
	return sort(rules, (a, b) => (a.priority - b.priority) || (a.order - b.order));
}
