# frozen_string_literal: true

module Split
  class DashboardPaginator
    def initialize(collection, page_number, per)
      @collection = collection
      @page_number = page_number
      @per = per
    end

    def paginate
      from = (@page_number - 1) * @per
      return [] if from >= @collection.length

      @collection[from, [@per, @collection.length].min]
    end
  end
end
