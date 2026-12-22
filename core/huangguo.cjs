// Hano短剧（huangguoai.com）站源：只读公开接口，不含登录 / 评论 / 收藏等账号侧能力。
// 接口形态与西饭 / 河马一致（browseList / search / fetchEpisodeList / fetchPlayUrlSingle），
// 剧集编号带 huangguo: 前缀，分集编号 huangguo:<剧id>:<集号>。
// 封面是站点图片协议的 AES-CBC 加密字节，原生侧 HGImageCache 解密后显示（见该文件）。
// 播放是标准 HLS（AES-128 分片），原生侧走 AVPlayer 直连（HGMediaCache 的 .hls），不下载整集。
const axios = require('axios');
const { isPublicMediaUrl } = require('./shims/web-media-guard.js');

const ORIGIN = 'https://huangguoai.com';
// 接口入口：主域名在国内直连常被拦，站点自己的 CloudFront 入口国内可达，优先走它，失败再退主域名。
const API_ORIGINS = ['https://d2f1636icqru0f.cloudfront.net', ORIGIN];
let apiOrigin = API_ORIGINS[0];
const UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';
const ID = /^\d{1,30}$/;
const RANKS = [
  { slug: 'rank-hot', label: '热播榜', type: 'hot' },
  { slug: 'rank-recommend', label: '推荐榜', type: 'recommend' },
  { slug: 'rank-rising', label: '飙升榜', type: 'rising' },
];
let genreCache;

function plainText(value) {
  return String(value || '').replace(/<[^>]*>/g, '').trim();
}

function httpsUrl(value) {
  try {
    const url = new URL(value);
    return url.protocol === 'https:' && !url.username && !url.password && isPublicMediaUrl(url.href) ? url.href : '';
  } catch (_) { return ''; }
}

function parseId(value, episode = false) {
  const parts = String(value || '').split(':');
  if (parts[0] !== 'huangguo' || parts.length !== (episode ? 3 : 2) || !parts.slice(1).every(part => ID.test(part))) {
    throw new Error('Hano剧集编号无效');
  }
  return { videoId: parts[1], epNum: parts[2], seriesId: parts.slice(0, 2).join(':') };
}

async function requestOnce(origin, apiPath, options, timeout) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeout);
  try {
    const { data } = await axios({
      url: origin + apiPath,
      method: options.method || 'GET',
      params: options.params,
      data: options.data,
      headers: { 'User-Agent': UA, Accept: 'application/json, text/plain, */*', Referer: `${ORIGIN}/`, Origin: ORIGIN },
      timeout, signal: controller.signal, maxRedirects: 0, maxContentLength: 8 * 1024 * 1024,
    });
    if (!data || typeof data !== 'object' || data.data === undefined) throw new Error('invalid result');
    if (Number(data.status) === 0) throw new Error(plainText(data.msg).slice(0, 60) || 'Hano来源暂不可用');
    return data.data;
  } finally { clearTimeout(timer); }
}

async function request(apiPath, options = {}) {
  const deadline = Number(options.deadline) > 0 ? options.deadline : Date.now() + 15000;
  const origins = [apiOrigin, ...API_ORIGINS.filter(o => o !== apiOrigin)];
  let lastError;
  for (const origin of origins) {
    const remaining = deadline - Date.now();
    if (remaining <= 0) break;
    try {
      const data = await requestOnce(origin, apiPath, options, Math.min(10000, remaining));
      apiOrigin = origin;
      return data;
    } catch (error) {
      lastError = error;
      // 业务错误（站方明确返回）换入口也没用，直接抛；网络/HTTP 错误才换下一个入口
      if (error.message && !/^(invalid result|请求失败)/.test(error.message) && !error.response && !error.code) throw error;
    }
  }
  throw new Error(Date.now() >= deadline ? 'Hano加载超时，请重试' : 'Hano来源暂不可用，请稍后重试');
}

function normalizeItem(item) {
  const id = String(item?.id ?? item?.video_id ?? '');
  const title = plainText(item?.title);
  if (!ID.test(id) || !title) return null;
  const score = Number(item.score);
  const plays = Number(item.hot ?? item.metrics?.play ?? item.metric_value);
  return {
    series_id: `huangguo:${id}`,
    series_title: title,
    cover: httpsUrl(item.cover),
    episode_count: Number(item.total_episodes ?? item.episode_count) || 0,
    description: plainText(item.description || item.synopsis),
    tags: Array.isArray(item.tags)
      ? item.tags.map(t => plainText(typeof t === 'string' ? t : t?.name)).filter(Boolean).slice(0, 4)
      : [],
    plays: Number.isFinite(plays) && plays > 0 ? Math.round(plays) : undefined,
    heat: Number.isFinite(score) && score > 0 ? `${score.toFixed(1)}分` : undefined,
    badge: item.is_original ? '原创' : item.is_hot ? '热播' : undefined,
    rank: Number(item.rank) || undefined,
    source: 'huangguo',
    url: `${ORIGIN}/video/${id}/`,
  };
}

function normalizeList(data, page, genres = []) {
  const rows = Array.isArray(data?.items) ? data.items : Array.isArray(data?.list) ? data.list : Array.isArray(data) ? data : [];
  const seen = new Set();
  const results = rows.map(normalizeItem).filter(item => {
    if (!item || seen.has(item.series_id)) return false;
    seen.add(item.series_id);
    return true;
  });
  const pages = Number(data?.pagination?.pages) || 0;
  const hasMore = results.length > 0 && (pages > 0 ? page < pages : false);
  return {
    success: true, results, page, total: Number(data?.pagination?.total) || 0, totalPages: pages,
    hasMore, nextPage: hasMore ? page + 1 : null, genres,
    pageTitle: 'Hano短剧', sourceUrl: ORIGIN,
  };
}

async function genres(forceRefresh) {
  if (!forceRefresh && genreCache?.expires > Date.now()) return genreCache.items;
  let items = [];
  try {
    const data = await request('/api/site/categories/video');
    const rows = Array.isArray(data?.items) ? data.items : [];
    items = rows
      .filter(row => ID.test(String(row?.id ?? '')) && plainText(row?.name))
      .sort((a, b) => (Number(b.sort) || 0) - (Number(a.sort) || 0))
      .map(row => ({ slug: `cate-${row.id}`, label: plainText(row.name) }));
  } catch (_) { /* 分类拿不到就只剩榜单，不挡列表 */ }
  items = [...RANKS.map(({ slug, label }) => ({ slug, label })), ...items];
  genreCache = { expires: Date.now() + 300000, items };
  return items;
}

async function browseList(options = {}) {
  try {
    const { genre = '', page = 1, forceRefresh = false } = options || {};
    const pg = Math.max(1, Number.parseInt(page, 10) || 1);
    const items = await genres(forceRefresh);
    const slug = String(genre || '');
    if (slug) {
      const rank = RANKS.find(r => r.slug === slug);
      if (rank) {
        const data = await request(`/api/ranks/${rank.type}`);
        return normalizeList(data, 1, items);
      }
      const cate = slug.match(/^cate-(\d{1,30})$/);
      if (!cate) throw new Error('Hano题材无效，请重新选择');
      const data = await request('/api/videos', { params: { cate_id: cate[1], page: pg, size: 30 } });
      return normalizeList(data, pg, items);
    }
    const data = await request('/api/videos', { params: { page: pg, size: 30 } });
    return normalizeList(data, pg, items);
  } catch (error) { return { success: false, error: error.message }; }
}

async function search(keyword, page = 1, options = {}) {
  try {
    const kw = String(keyword || '').trim();
    if (!kw) throw new Error('请输入搜索关键词');
    const pg = Math.max(1, Number.parseInt(page, 10) || 1);
    const data = await request('/api/search', { params: { q: kw, page: pg, size: 20 }, deadline: options.deadline });
    return normalizeList(data, pg);
  } catch (error) { return { success: false, error: error.message }; }
}

async function hotSearch() {
  try {
    const data = await request('/api/search/hot');
    const rows = Array.isArray(data?.items) ? data.items : [];
    const seen = new Set();
    const items = rows
      .map(row => ({ word: plainText(row?.word), heat: Number(row?.heat) || 0 }))
      .filter(item => item.word && !seen.has(item.word) && seen.add(item.word))
      .slice(0, 20);
    return { success: true, items };
  } catch (error) { return { success: false, error: error.message, items: [] }; }
}

async function detail(seriesId) {
  const { videoId } = parseId(seriesId);
  const data = await request(`/api/videos/${videoId}`);
  if (!data || typeof data !== 'object' || String(data.id ?? videoId) !== videoId || !Array.isArray(data.episodes)) {
    throw new Error('Hano返回的剧集与请求不一致');
  }
  return data;
}

async function fetchEpisodeList(seriesId) {
  const data = await detail(seriesId);
  const series_title = plainText(data.title) || '未命名短剧';
  const cover = httpsUrl(data.cover);
  const seen = new Set();
  const episodes = data.episodes
    .filter(ep => Number.isSafeInteger(Number(ep?.ep_num)) && Number(ep.ep_num) > 0 && !seen.has(Number(ep.ep_num)) && seen.add(Number(ep.ep_num)))
    .map(ep => ({
      vid: `${seriesId}:${Number(ep.ep_num)}`,
      vid_index: Number(ep.ep_num),
      title: plainText(ep.title),
      series_id: seriesId, series_title, cover,
      locked: Number(ep.status) === 0,
      source: 'huangguo',
    }))
    .sort((a, b) => a.vid_index - b.vid_index);
  if (!episodes.length) throw new Error('Hano分集列表为空');
  return {
    series_id: seriesId, series_title, cover,
    description: plainText(data.description || data.synopsis),
    total: episodes.length, episodes, source: 'huangguo',
  };
}

async function fetchPlayUrlSingle(vid, sid) {
  try {
    const id = parseId(vid, true);
    if (sid && String(sid) !== id.seriesId) throw new Error('Hano分集不属于当前剧集');
    // 请求体必须是空 JSON：带 id / ep 会被上游判为「播放参数无效」
    const data = await request(`/api/videos/${id.videoId}/episodes/${id.epNum}/playback`, { method: 'POST', data: {} });
    const streams = data?.streams && typeof data.streams === 'object' ? data.streams : {};
    const headers = {};
    if (data?.cdn?.authKey && data?.cdn?.authValue) headers[String(data.cdn.authKey)] = String(data.cdn.authValue);
    const variants = [];
    const seen = new Set();
    for (const [key, codec] of [['main', 'h264'], ['hevc', 'hevc'], ['preview', 'h264']]) {
      const url = httpsUrl(streams[key]);
      if (!url || seen.has(url)) continue;
      // preview 与 main 不同址时只是试看片段，有正片就不给它
      if (key === 'preview' && variants.length) continue;
      seen.add(url);
      variants.push({ url, codec, quality: '', userAgent: UA, referer: `${ORIGIN}/`, headers });
    }
    if (!variants.length) {
      return { url: null, spadeA: null, codec: null, source: 'huangguo', locked: true,
        error: `第 ${id.epNum} 集暂未拿到播放地址，可能需要登录或已下架` };
    }
    return { url: variants[0].url, variants, spadeA: null, codec: variants[0].codec, source: 'huangguo',
      referer: `${ORIGIN}/`, userAgent: UA, headers };
  } catch (error) {
    return { url: null, spadeA: null, codec: null, source: 'huangguo', error: error.message };
  }
}

module.exports = { browseList, search, hotSearch, fetchEpisodeList, fetchPlayUrlSingle };
