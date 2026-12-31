// Runs in the background on phones that turned notifications on, even when
// ChoreMate is closed. PushSubscription#deliver sends what arrives here.

self.addEventListener("push", (event) => {
  const { title, body, path } = event.data.json()

  event.waitUntil(self.registration.showNotification(title, {
    body: body,
    icon: "/icon-512.png",
    data: { path: path }
  }))
})

// Tapping a notification opens the chore, in ChoreMate if it's already open.
self.addEventListener("notificationclick", (event) => {
  event.notification.close()
  const path = event.notification.data.path

  event.waitUntil((async () => {
    const windows = await self.clients.matchAll({ type: "window", includeUncontrolled: true })

    for (const openWindow of windows) {
      try {
        const focused = await openWindow.focus()
        await focused.navigate(path)
        return
      } catch (error) {
        // This window can't be steered from here, so try the next one.
      }
    }

    await self.clients.openWindow(path)
  })())
})
