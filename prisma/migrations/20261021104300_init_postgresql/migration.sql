-- CreateSchema
CREATE SCHEMA IF NOT EXISTS "public";

-- CreateTable
CREATE TABLE "Session" (
    "id" TEXT NOT NULL,
    "shop" TEXT NOT NULL,
    "state" TEXT NOT NULL,
    "isOnline" BOOLEAN NOT NULL DEFAULT false,
    "scope" TEXT,
    "expires" TIMESTAMP(3),
    "accessToken" TEXT NOT NULL,
    "userId" BIGINT,
    "firstName" TEXT,
    "lastName" TEXT,
    "email" TEXT,
    "accountOwner" BOOLEAN NOT NULL DEFAULT false,
    "locale" TEXT,
    "collaborator" BOOLEAN DEFAULT false,
    "emailVerified" BOOLEAN DEFAULT false,
    "refreshToken" TEXT,
    "refreshTokenExpires" TIMESTAMP(3),

    CONSTRAINT "Session_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Category" (
    "id" TEXT NOT NULL,
    "shop" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "slug" TEXT NOT NULL,
    "description" TEXT,
    "sortOrder" INTEGER NOT NULL DEFAULT 0,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "Category_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "FAQ" (
    "id" TEXT NOT NULL,
    "shop" TEXT NOT NULL,
    "categoryId" TEXT,
    "question" TEXT NOT NULL,
    "answer" TEXT NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'draft',
    "sortOrder" INTEGER NOT NULL DEFAULT 0,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "FAQ_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Group" (
    "id" TEXT NOT NULL,
    "shop" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "slug" TEXT NOT NULL,
    "description" TEXT,
    "sortOrder" INTEGER NOT NULL DEFAULT 0,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "Group_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "FaqGroup" (
    "faqId" TEXT NOT NULL,
    "groupId" TEXT NOT NULL,
    "sortOrder" INTEGER NOT NULL DEFAULT 0,

    CONSTRAINT "FaqGroup_pkey" PRIMARY KEY ("faqId","groupId")
);

-- CreateTable
CREATE TABLE "FaqProduct" (
    "faqId" TEXT NOT NULL,
    "productGid" TEXT NOT NULL,
    "sortOrder" INTEGER NOT NULL DEFAULT 0,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "FaqProduct_pkey" PRIMARY KEY ("faqId","productGid")
);

-- CreateTable
CREATE TABLE "FaqCollection" (
    "faqId" TEXT NOT NULL,
    "collectionGid" TEXT NOT NULL,
    "sortOrder" INTEGER NOT NULL DEFAULT 0,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "FaqCollection_pkey" PRIMARY KEY ("faqId","collectionGid")
);

-- CreateTable
CREATE TABLE "FaqAnalyticsEvent" (
    "id" TEXT NOT NULL,
    "shop" TEXT NOT NULL,
    "eventType" TEXT NOT NULL,
    "faqId" TEXT,
    "categoryId" TEXT,
    "groupId" TEXT,
    "productGid" TEXT,
    "collectionGid" TEXT,
    "occurredAt" TIMESTAMP(3) NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "FaqAnalyticsEvent_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "Category_shop_idx" ON "Category"("shop");

-- CreateIndex
CREATE UNIQUE INDEX "Category_shop_slug_key" ON "Category"("shop", "slug");

-- CreateIndex
CREATE INDEX "FAQ_shop_idx" ON "FAQ"("shop");

-- CreateIndex
CREATE INDEX "FAQ_categoryId_idx" ON "FAQ"("categoryId");

-- CreateIndex
CREATE INDEX "Group_shop_idx" ON "Group"("shop");

-- CreateIndex
CREATE UNIQUE INDEX "Group_shop_slug_key" ON "Group"("shop", "slug");

-- CreateIndex
CREATE INDEX "FaqGroup_groupId_sortOrder_idx" ON "FaqGroup"("groupId", "sortOrder");

-- CreateIndex
CREATE INDEX "FaqGroup_faqId_idx" ON "FaqGroup"("faqId");

-- CreateIndex
CREATE INDEX "FaqProduct_productGid_idx" ON "FaqProduct"("productGid");

-- CreateIndex
CREATE INDEX "FaqProduct_faqId_sortOrder_idx" ON "FaqProduct"("faqId", "sortOrder");

-- CreateIndex
CREATE INDEX "FaqCollection_collectionGid_idx" ON "FaqCollection"("collectionGid");

-- CreateIndex
CREATE INDEX "FaqCollection_faqId_sortOrder_idx" ON "FaqCollection"("faqId", "sortOrder");

-- CreateIndex
CREATE INDEX "FaqAnalyticsEvent_shop_eventType_occurredAt_idx" ON "FaqAnalyticsEvent"("shop", "eventType", "occurredAt");

-- CreateIndex
CREATE INDEX "FaqAnalyticsEvent_shop_faqId_occurredAt_idx" ON "FaqAnalyticsEvent"("shop", "faqId", "occurredAt");

-- CreateIndex
CREATE INDEX "FaqAnalyticsEvent_shop_categoryId_occurredAt_idx" ON "FaqAnalyticsEvent"("shop", "categoryId", "occurredAt");

-- CreateIndex
CREATE INDEX "FaqAnalyticsEvent_shop_groupId_occurredAt_idx" ON "FaqAnalyticsEvent"("shop", "groupId", "occurredAt");

-- AddForeignKey
ALTER TABLE "FAQ" ADD CONSTRAINT "FAQ_categoryId_fkey" FOREIGN KEY ("categoryId") REFERENCES "Category"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "FaqGroup" ADD CONSTRAINT "FaqGroup_faqId_fkey" FOREIGN KEY ("faqId") REFERENCES "FAQ"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "FaqGroup" ADD CONSTRAINT "FaqGroup_groupId_fkey" FOREIGN KEY ("groupId") REFERENCES "Group"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "FaqProduct" ADD CONSTRAINT "FaqProduct_faqId_fkey" FOREIGN KEY ("faqId") REFERENCES "FAQ"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "FaqCollection" ADD CONSTRAINT "FaqCollection_faqId_fkey" FOREIGN KEY ("faqId") REFERENCES "FAQ"("id") ON DELETE CASCADE ON UPDATE CASCADE;

