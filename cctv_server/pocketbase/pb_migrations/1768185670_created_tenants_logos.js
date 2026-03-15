/// <reference path="../pb_data/types.d.ts" />
migrate((db) => {
  const collection = new Collection({
    "id": "mlo8reysddosz2g",
    "created": "2026-01-12 02:41:10.933Z",
    "updated": "2026-01-12 02:41:10.933Z",
    "name": "tenants_logos",
    "type": "base",
    "system": false,
    "schema": [
      {
        "system": false,
        "id": "field_tenant_id",
        "name": "tenant_id",
        "type": "text",
        "required": true,
        "presentable": false,
        "unique": false,
        "options": {
          "min": 1,
          "max": null,
          "pattern": ""
        }
      },
      {
        "system": false,
        "id": "field_file",
        "name": "file",
        "type": "file",
        "required": true,
        "presentable": false,
        "unique": false,
        "options": {
          "maxSelect": 1,
          "maxSize": 10485760,
          "mimeTypes": [
            "image/jpeg",
            "image/png",
            "image/gif",
            "image/webp",
            "image/svg+xml"
          ],
          "thumbs": [
            "100x100",
            "200x200"
          ],
          "protected": false
        }
      },
      {
        "system": false,
        "id": "field_description",
        "name": "description",
        "type": "text",
        "required": false,
        "presentable": false,
        "unique": false,
        "options": {
          "min": null,
          "max": null,
          "pattern": ""
        }
      }
    ],
    "indexes": [],
    "listRule": "",
    "viewRule": "",
    "createRule": "",
    "updateRule": "",
    "deleteRule": "",
    "options": {}
  });

  return Dao(db).saveCollection(collection);
}, (db) => {
  const dao = new Dao(db);
  const collection = dao.findCollectionByNameOrId("mlo8reysddosz2g");

  return dao.deleteCollection(collection);
})
