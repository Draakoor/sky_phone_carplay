import { createRouter, createWebHashHistory } from 'vue-router'
const component = () => import('../carplay/CarplayShell.vue')
export const router = createRouter({
  history: createWebHashHistory(),
  routes: [
    {
      path: '/carplay/music/library',
      name: 'carplay-library',
      component,
      meta: { carplayApp: 'music', musicPage: 'library' },
    },
    {
      path: '/carplay/music/playlists/:playlistId',
      name: 'carplay-playlist',
      component,
      meta: { carplayApp: 'music', musicPage: 'library' },
    },
    ...['home', 'music', 'info', 'control', 'autopilot', 'camera', 'settings'].map((app) => ({
      path: app === 'home' ? '/carplay' : `/carplay/${app}`,
      name: `carplay-${app}`,
      component,
      meta: { carplayApp: app },
    })),
    { path: '/:pathMatch(.*)*', redirect: '/carplay' },
  ],
})
