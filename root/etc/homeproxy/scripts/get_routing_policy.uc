/* SPDX-License-Identifier: GPL-2.0-only */

import { cursor } from 'uci';
import { getRoutingPolicy } from 'routing_policy';

const uci = cursor();
uci.load('homeproxy');
const policy = getRoutingPolicy(uci);
printf('%s %d\n', policy.mode, policy.groups ? 1 : 0);
