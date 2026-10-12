import { authenticate } from "../shopify.server";
import prisma from "../db.server";
import { recordFaqAnalyticsEvents } from "../utils/faqAnalytics.server";

export async function loader({ request }) {
  const { session } = await authenticate.public.appProxy(request);

  if (!session?.shop) {
    return Response.json(
      { success: false, error: "Shop could not be identified." },
      { status: 401 },
    );
  }

  const shop = session.shop;
  const url = new URL(request.url);

  const productId = url.searchParams.get("product_id")?.trim() || "";

  const productGid = /^\d+$/.test(productId)
    ? `gid://shopify/Product/${productId}`
    : null;

  const where = {
    shop,
    status: "published",
  };

  if (productGid) {
    where.OR = [
      {
        products: {
          none: {},
        },
      },
      {
        products: {
          some: {
            productGid,
          },
        },
      },
    ];
  }

  const [faqs, categories] = await Promise.all([
    prisma.faq.findMany({
      where,
      include: {
        category: true,
      },
      orderBy: [
        {
          sortOrder: "asc",
        },
        {
          createdAt: "asc",
        },
        {
          id: "asc",
        },
      ],
    }),

    prisma.category.findMany({
      where: {
        shop,
      },
      orderBy: [
        {
          sortOrder: "asc",
        },
        {
          name: "asc",
        },
        {
          id: "asc",
        },
      ],
    }),
  ]);

  return Response.json({
    success: true,

    context: {
      productId: productGid,
    },

    faqs: faqs.map((faq) => ({
      id: faq.id,
      question: faq.question,
      answer: faq.answer,
      status: faq.status,
      sortOrder: faq.sortOrder,

      category: faq.category
        ? {
            id: faq.category.id,
            name: faq.category.name,
            slug: faq.category.slug,
          }
        : null,
    })),

    categories: categories.map((category) => ({
      id: category.id,
      name: category.name,
      slug: category.slug,
      sortOrder: category.sortOrder,
    })),
  });
}

export async function action({ request }) {
  const { session } = await authenticate.public.appProxy(request);

  if (!session?.shop) {
    return Response.json(
      {
        success: false,
        error: "Shop could not be identified.",
      },
      {
        status: 401,
      },
    );
  }

  if (request.method !== "POST") {
    return Response.json(
      {
        success: false,
        error: "Method not allowed.",
      },
      {
        status: 405,
        headers: {
          Allow: "POST",
        },
      },
    );
  }

  const contentLength = Number(request.headers.get("content-length") || 0);

  if (contentLength > 32 * 1024) {
    return Response.json(
      {
        success: false,
        error: "Analytics payload is too large.",
      },
      {
        status: 413,
      },
    );
  }

  try {
    const contentType = request.headers.get("content-type") || "";

    if (!contentType.includes("application/json")) {
      return Response.json(
        {
          success: false,
          error: "Unsupported content type.",
        },
        {
          status: 415,
        },
      );
    }

    const body = await request.json();

    const result = await recordFaqAnalyticsEvents({
      shop: session.shop,
      events: body?.events,
    });

    return Response.json({
      success: true,
      accepted: result.accepted,
    });
  } catch (error) {
    console.error("FAQFlow analytics ingestion error:", error);

    return Response.json(
      {
        success: false,
        error: "Unable to record analytics.",
      },
      {
        status: 500,
      },
    );
  }
}
