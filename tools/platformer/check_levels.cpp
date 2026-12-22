// Can every platformer level be finished, and where can Pip get stuck? (THE-261.) A tool we run by hand, not used
// by the game. It copies Pip's movement from scripts/minigames/platformer.gd (keep the numbers the same) and tries
// every way to run, jump and fart from the start. Walkers are left out: they can always be stomped or farted at.
//   g++ -O2 -o /tmp/check_levels tools/platformer/check_levels.cpp
//   python3 tools/platformer/check_levels.py            (feeds it every level and prints the result)
// stdin: "width height", the rows top first, the secret ("x y", -1 -1 for none), then checkpoints "x y" until the end.
// stdout: "secret 1|0" (he can get to it and still finish), "goal 1|0", "nofart 1|0", "far X" (furthest column reached), "stuck x y" for each standing cell he can
// reach but can't finish from, "stand x y" for each he can finish from,
// "path x y" for each standing cell on the way he took,
// and "keys dir act" for what he pressed, 4 ticks each (act: 0 nothing, 1 jump held, 2 fart).
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <algorithm>
#include <iostream>
#include <set>
#include <string>
#include <unordered_map>
#include <vector>
using namespace std;

const double HALF_W = .32, BODY_H = 1.5, RUN = 7.5, GA = 60, GD = 70, AA = 38, AD = 14, JUMP = 16.5, FART = 11.5;
const double GRAV = 38, FALL = 1.35, CUT = 2.6, TERM = 24, KILL = -4, DT = 1.0 / 60;
const int TICKS = 4;  // how long he keeps to one choice

int W, H, SX, SY;
vector<string> rows;
char at(int x, int y) { return x < 0 || x >= W ? '#' : y < 0 || y >= H ? '.' : rows[H - 1 - y][x]; }
bool solid(int x, int y) { return at(x, y) == '#'; }

struct S { double x, y, vx, vy; bool ground, air, held; };
enum { ALIVE, DEAD, WON };

bool hits(double l, double r, double b, double t) {
	for (int y = floor(b); y <= floor(t - .0001); y++)
		for (int x = floor(l); x <= floor(r - .0001); x++)
			if (solid(x, y)) return true;
	return false;
}

int tick(S &s, int dir, bool jump, bool fart, bool hold) {
	double target = dir * RUN, acc = dir ? (s.ground ? GA : AA) : (s.ground ? GD : AD);
	s.vx = s.vx < target ? min(s.vx + acc * DT, target) : max(s.vx - acc * DT, target);
	if (jump && s.ground) { s.vy = JUMP; s.ground = false; }
	else if (fart && !s.ground && s.air) { s.air = false; s.vy = FART; }
	double g = GRAV;
	if (s.vy < 0) g *= FALL; else if (!hold) g *= CUT;
	s.vy = max(s.vy - g * DT, -TERM);
	double nx = s.x + s.vx * DT;
	if (s.vx != 0 && hits(nx - HALF_W, nx + HALF_W, s.y + .001, s.y + BODY_H)) {
		nx = s.vx > 0 ? floor(nx + HALF_W) - HALF_W - .0005 : floor(nx - HALF_W) + 1 + HALF_W + .0005;
		s.vx = 0;
	}
	s.x = nx;
	double ny = s.y + s.vy * DT;
	int l = floor(s.x - HALF_W + .001), r = floor(s.x + HALF_W - .001);
	s.ground = false;
	if (s.vy <= 0) {
		for (int top = floor(s.y + .0005); top >= ceil(ny - .0005) && !s.ground; top--)
			for (int x = l; x <= r; x++)
				if (at(x, top - 1) == '#' || at(x, top - 1) == '=') { ny = top; s.vy = 0; s.ground = s.air = true; break; }
	} else {
		int head = floor(ny + BODY_H);
		for (int x = l; x <= r; x++) if (solid(x, head)) { ny = head - BODY_H - .0005; s.vy = 0; break; }
	}
	s.y = ny;
	if (s.y < KILL) return DEAD;
	double L = s.x - HALF_W + .05, R = s.x + HALF_W - .05, B = s.y + .05, T = s.y + BODY_H;
	for (int y = floor(B) - 1; y <= floor(T); y++)
		for (int x = floor(L); x <= floor(R); x++) {
			if (at(x, y) == '^' && x + .2 < R && x + .8 > L && y < T && y + .45 > B) return DEAD;
			if (at(x, y) == 'F' && x + .2 < R && x + .8 > L && y < T && y + 1.8 > B) return WON;
		}
	return ALIVE;
}

uint64_t key(const S &s) {
	uint64_t x = llround(s.x * 5), y = llround(s.y * 5) + 40, vx = llround(s.vx / 2.5) + 4, vy = llround(s.vy / 2.5) + 12;
	return x | y << 14 | vx << 26 | vy << 31 | uint64_t(s.ground) << 37 | uint64_t(s.air) << 38;
}

struct Result { bool won = false, secret = false; int far = 0; set<pair<int, int>> stuck, stand; vector<pair<int, int>> path, keys; };

// `quick` stops at the first way through, and doesn't look for places to get stuck.
Result search(S start, bool farts, bool quick) {
	Result out;
	vector<S> q{start};
	vector<int> parent{-1};
	vector<pair<int, int>> did{{0, 0}};  // the choice that led to each
	pair<int, int> last;
	vector<vector<int>> back(1);
	unordered_map<uint64_t, int> seen{{key(start), 0}};
	vector<int> winners;
	for (size_t i = 0; i < q.size() && !(quick && !winners.empty()); i++) {
		out.far = max(out.far, int(q[i].x));
		for (int dir = -1; dir <= 1; dir++)
			for (int act = 0; act < 3; act++) {  // let go, hold (jumps from the ground), fart
				if (act == 2 && (!farts || q[i].ground || !q[i].air)) continue;
				S s = q[i];
				int r = ALIVE;
				for (int t = 0; t < TICKS && r == ALIVE; t++) r = tick(s, dir, act == 1 && t == 0, act == 2 && t == 0, act >= 1);
				if (r == DEAD) continue;
				if (r == WON) { if (winners.empty()) last = {dir, act}; winners.push_back(i); continue; }
				auto [it, fresh] = seen.try_emplace(key(s), int(q.size()));
				if (fresh) { q.push_back(s); parent.push_back(i); did.push_back({dir, act}); back.emplace_back(); }
				back[it->second].push_back(i);
			}
	}
	out.won = !winners.empty();
	if (!out.won || quick) return out;
	for (int i = winners[0]; i >= 0; i = parent[i])
		if (q[i].ground) out.path.push_back({int(floor(q[i].x)), int(lround(q[i].y))});
	out.keys.push_back(last);
	for (int i = winners[0]; parent[i] >= 0; i = parent[i]) out.keys.push_back(did[i]);
	reverse(out.keys.begin(), out.keys.end());
	reverse(out.path.begin(), out.path.end());
	vector<char> good(q.size());
	vector<int> todo = winners;
	for (int w : winners) good[w] = 1;
	while (!todo.empty()) {
		int i = todo.back(); todo.pop_back();
		for (int b : back[i]) if (!good[b]) { good[b] = 1; todo.push_back(b); }
	}
	set<pair<int, int>> fine;
	for (size_t i = 0; i < q.size(); i++)  // the ice cream's box, as _touch_things has it
		if (good[i] && fabs(q[i].x - SX - .5) < .6 && q[i].y < SY + .8 && q[i].y + BODY_H > SY) out.secret = true;
	for (size_t i = 0; i < q.size(); i++) if (q[i].ground && good[i]) fine.insert({int(floor(q[i].x)), int(lround(q[i].y))});
	out.stand = fine;
	for (size_t i = 0; i < q.size(); i++) {
		pair<int, int> c{int(floor(q[i].x)), int(lround(q[i].y))};
		if (q[i].ground && !good[i] && !fine.count(c)) out.stuck.insert(c);
	}
	return out;
}

int main() {
	cin >> W >> H;
	rows.resize(H);
	for (auto &r : rows) cin >> r;
	cin >> SX >> SY;
	S start{.5, 1, 0, 0, false, true, false};
	for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) if (at(x, y) == 'S') { start.x = x + .5; start.y = y; }
	Result r = search(start, true, false);
	printf("secret %d\ngoal %d\nnofart %d\nfar %d\n", r.secret, r.won, search(start, false, true).won, r.far);
	for (auto &c : r.stuck) printf("stuck %d %d\n", c.first, c.second);
	for (auto &c : r.stand) printf("stand %d %d\n", c.first, c.second);
	pair<int, int> last{-1, -1};
	for (auto &c : r.path) if (c != last) { printf("path %d %d\n", c.first, c.second); last = c; }
	for (auto &c : r.keys) printf("keys %d %d\n", c.first, c.second);
	int x, y;
	while (cin >> x >> y) printf("checkpoint %d %d %d\n", x, y, search({x + .5, double(y), 0, 0, false, true, false}, true, true).won);
}
